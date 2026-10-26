using System.Data;
using Npgsql;

const string Usage = "Usage: dotnet run --project tools/scripts/character-reset/CharacterReset.csproj -- (--name \"First Last\" | --id <uuid>) [--apply]";
string? name = null;
Guid? requestedId = null;
bool apply = false;
for (int i = 0; i < args.Length; i++)
{
	if (args[i] == "--name" && i + 1 < args.Length)
	{
		name = args[++i].Trim();
	}
	else if (args[i] == "--id" && i + 1 < args.Length && Guid.TryParse(args[++i], out Guid parsedId))
	{
		requestedId = parsedId;
	}
	else if (args[i] == "--apply")
	{
		apply = true;
	}
	else
	{
		Console.Error.WriteLine(Usage);
		return 2;
	}
}

if ((string.IsNullOrWhiteSpace(name) == (requestedId is null))
	|| (name is not null && (name.Length > 129 || name.Split(' ', StringSplitOptions.RemoveEmptyEntries).Length < 2)))
{
	Console.Error.WriteLine(Usage);
	return 2;
}

string[] nameParts = name?.Split(' ', 2, StringSplitOptions.RemoveEmptyEntries) ?? [];
string connectionString = Environment.GetEnvironmentVariable("ConnectionStrings__Postgres")
	?? throw new InvalidOperationException("ConnectionStrings__Postgres is not configured in this environment.");

await using var dataSource = NpgsqlDataSource.Create(connectionString);
await using var connection = await dataSource.OpenConnectionAsync();

const string NamePreviewSql = """
	SELECT character.item_id, character.first_name, character.last_name, character.status,
		outfit.item_id AS outfit_id, count(clothing.item_id) AS clothing_count
	FROM characters AS character
	LEFT JOIN inventory_contents AS equipped
		ON equipped.inventory_id = character.item_id AND equipped.slot = 1
	LEFT JOIN clothing_outfits AS outfit ON outfit.item_id = equipped.item_id
	LEFT JOIN inventory_contents AS outfit_contents ON outfit_contents.inventory_id = outfit.item_id
	LEFT JOIN clothing_items AS clothing ON clothing.item_id = outfit_contents.item_id
	WHERE lower(character.first_name) = lower(@firstName)
		AND lower(character.last_name) = lower(@lastName)
	GROUP BY character.item_id, character.first_name, character.last_name, character.status, outfit.item_id
	ORDER BY character.item_id;
	""";
const string IdPreviewSql = """
	SELECT character.item_id, character.first_name, character.last_name, character.status,
		outfit.item_id AS outfit_id, count(clothing.item_id) AS clothing_count
	FROM characters AS character
	LEFT JOIN inventory_contents AS equipped
		ON equipped.inventory_id = character.item_id AND equipped.slot = 1
	LEFT JOIN clothing_outfits AS outfit ON outfit.item_id = equipped.item_id
	LEFT JOIN inventory_contents AS outfit_contents ON outfit_contents.inventory_id = outfit.item_id
	LEFT JOIN clothing_items AS clothing ON clothing.item_id = outfit_contents.item_id
	WHERE character.item_id = @id
	GROUP BY character.item_id, character.first_name, character.last_name, character.status, outfit.item_id
	ORDER BY character.item_id;
	""";

var matches = new List<CharacterPreview>();
await using (var preview = new NpgsqlCommand(requestedId is null ? NamePreviewSql : IdPreviewSql, connection))
{
	if (requestedId is Guid id)
		preview.Parameters.AddWithValue("id", id);
	else
	{
		preview.Parameters.AddWithValue("firstName", nameParts[0]);
		preview.Parameters.AddWithValue("lastName", nameParts[1]);
	}
	await using var reader = await preview.ExecuteReaderAsync();
	while (await reader.ReadAsync())
	{
		matches.Add(new CharacterPreview(
			reader.GetGuid(0),
			reader.GetString(1),
			reader.GetString(2),
			reader.GetInt16(3),
			reader.IsDBNull(4) ? null : reader.GetGuid(4),
			reader.GetInt64(5)));
	}
}

if (matches.Count != 1)
{
	Console.Error.WriteLine(matches.Count == 0
		? $"Не знайдено персонажа «{name ?? requestedId.ToString()}»."
		: $"Знайдено кілька персонажів «{name}»; зміни не внесено. Запусти команду з CHARACTER_ID=<uuid>.");
	return 1;
}

CharacterPreview character = matches[0];
if (character.OutfitId is null)
{
	Console.Error.WriteLine($"У персонажа «{character.FirstName} {character.LastName}» не знайдено активний оутфіт. Зміни не внесено.");
	return 1;
}

Console.WriteLine($"Персонаж: {character.FirstName} {character.LastName} ({character.Id})");
Console.WriteLine($"Поточний статус: {character.Status}; активний оутфіт: {character.OutfitId}; одягу в оутфіті: {character.ClothingCount}");
Console.WriteLine("Буде встановлено статус створення (1) і видалено лише предмети одягу з активного оутфіта.");
Console.WriteLine("Ім’я, зовнішність, інші речі та сам оутфіт залишаться без змін.");

if (!apply)
{
	Console.WriteLine("Перегляд без змін. Для виконання додай APPLY=1.");
	return 0;
}

await using var transaction = await connection.BeginTransactionAsync(IsolationLevel.ReadCommitted);
await using (var lockCharacter = new NpgsqlCommand("SELECT 1 FROM characters WHERE item_id = @id FOR UPDATE;", connection, transaction))
{
	lockCharacter.Parameters.AddWithValue("id", character.Id);
	if (await lockCharacter.ExecuteScalarAsync() is null)
		throw new InvalidOperationException("Персонаж змінився після перевірки; зміни не внесено.");
}

Guid currentOutfitId;
await using (var lockOutfit = new NpgsqlCommand("""
	SELECT outfit.item_id
	FROM inventory_contents AS equipped
	JOIN clothing_outfits AS outfit ON outfit.item_id = equipped.item_id
	WHERE equipped.inventory_id = @characterId AND equipped.slot = 1
	FOR UPDATE OF outfit;
	""", connection, transaction))
{
	lockOutfit.Parameters.AddWithValue("characterId", character.Id);
	object? value = await lockOutfit.ExecuteScalarAsync();
	if (value is not Guid outfitId)
		throw new InvalidOperationException("Активний оутфіт змінився після перевірки; зміни не внесено.");
	currentOutfitId = outfitId;
}

if (currentOutfitId != character.OutfitId)
	throw new InvalidOperationException("Активний оутфіт змінився після перегляду; зміни не внесено.");

int deletedClothing;
await using (var deleteClothing = new NpgsqlCommand("""
	DELETE FROM inventory_items AS item
	USING inventory_contents AS contents, clothing_items AS clothing
	WHERE contents.inventory_id = @outfitId
		AND clothing.item_id = contents.item_id
		AND item.id = clothing.item_id;
	""", connection, transaction))
{
	deleteClothing.Parameters.AddWithValue("outfitId", currentOutfitId);
	deletedClothing = await deleteClothing.ExecuteNonQueryAsync();
}

if (deletedClothing > 0)
{
	await using var bumpRevision = new NpgsqlCommand(
		"UPDATE inventories SET revision = revision + 1 WHERE id = @outfitId;", connection, transaction);
	bumpRevision.Parameters.AddWithValue("outfitId", currentOutfitId);
	if (await bumpRevision.ExecuteNonQueryAsync() != 1)
		throw new InvalidOperationException("Не вдалося оновити версію оутфіта; транзакцію скасовано.");
}

await using (var resetStatus = new NpgsqlCommand(
	"UPDATE characters SET status = 1, updated_at = now() WHERE item_id = @id;", connection, transaction))
{
	resetStatus.Parameters.AddWithValue("id", character.Id);
	if (await resetStatus.ExecuteNonQueryAsync() != 1)
		throw new InvalidOperationException("Не вдалося змінити статус; транзакцію скасовано.");
}

await transaction.CommitAsync();
Console.WriteLine($"Готово: статус створення встановлено; видалено предметів одягу з оутфіта: {deletedClothing}.");
Console.WriteLine("Щоб сервер підхопив новий статус, персонаж має перепідключитися.");
return 0;

internal sealed record CharacterPreview(Guid Id, string FirstName, string LastName, short Status, Guid? OutfitId, long ClothingCount);
