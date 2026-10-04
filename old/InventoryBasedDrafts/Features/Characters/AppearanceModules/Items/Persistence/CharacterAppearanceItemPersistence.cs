using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Persistence;

/// <summary>
/// PostgreSQL-збереження параметрів предметів зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction) : ICharacterAppearanceItemRepository
{
	private const string FindByIdsSql = """
		SELECT
			item.id AS ItemId,
			item.type AS ItemType,
			appearance.data::text AS DataJson
		FROM character_appearance_items appearance
		INNER JOIN inventory_items item ON item.id = appearance.item_id
		WHERE item.id = ANY(@ItemIds);
		""";

	private const string SaveSql = """
		INSERT INTO character_appearance_items (item_id, data)
		VALUES (@ItemId, CAST(@DataJson AS jsonb));
		""";

	public async Task<IReadOnlyList<CharacterAppearanceItem>> FindByIdsAsync(
		IReadOnlyCollection<InventoryItemId> itemIds,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(itemIds);
		if (itemIds.Count == 0)
		{
			return [];
		}

		long[] ids = [.. itemIds.Select(static itemId => itemId.Value)];
		if (transaction.Connection is { } transactionConnection)
		{
			return await FindByIdsAsync(transactionConnection, ids, cancellationToken);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await FindByIdsAsync(connection, ids, cancellationToken);
	}

	public Task SaveAsync(
		CharacterAppearanceItem item,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		return transaction.ExecuteAsync(async transactionCancellationToken =>
		{
			NpgsqlConnection connection = transaction.Connection
				?? throw new InvalidOperationException("Збереження предмета зовнішності має виконуватися в PostgreSQL-транзакції.");
			CharacterAppearanceItemModel model = CharacterAppearanceItemModel.FromDomain(item);
			_ = await connection.ExecuteAsync(new CommandDefinition(
				SaveSql,
				model,
				transaction.Transaction,
				cancellationToken: transactionCancellationToken));
		}, cancellationToken);
	}

	private async Task<IReadOnlyList<CharacterAppearanceItem>> FindByIdsAsync(
		NpgsqlConnection connection,
		long[] itemIds,
		CancellationToken cancellationToken)
	{
		IEnumerable<CharacterAppearanceItemModel> models = await connection.QueryAsync<CharacterAppearanceItemModel>(
			new CommandDefinition(
				FindByIdsSql,
				new { ItemIds = itemIds },
				transaction.Transaction,
				cancellationToken: cancellationToken));
		return models.Select(static model => model.ToDomain()).ToArray();
	}
}
