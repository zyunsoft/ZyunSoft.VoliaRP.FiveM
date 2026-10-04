using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Persistence;

/// <summary>
/// Зберігає налаштування зовнішності персонажа в PostgreSQL.
/// </summary>
internal sealed class CharacterAppearanceCustomizationPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction) : ICharacterAppearanceCustomizationRepository
{
	private const string SelectSql = """
		SELECT
			character_item_id AS CharacterItemId,
			settings::text AS SettingsJson,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM character_appearance_customizations
		WHERE character_item_id = @CharacterId;
		""";

	private const string SaveSql = """
		INSERT INTO character_appearance_customizations (
			character_item_id,
			settings,
			created_at,
			updated_at
		)
		VALUES (
			@CharacterItemId,
			CAST(@SettingsJson AS jsonb),
			@CreatedAt,
			@UpdatedAt
		)
		ON CONFLICT (character_item_id)
		DO UPDATE SET
			settings = EXCLUDED.settings,
			updated_at = EXCLUDED.updated_at;
		""";

	public async Task<CharacterAppearanceCustomization?> FindAsync(
		InventoryItemId characterId,
		CancellationToken cancellationToken = default)
	{
		if (characterId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		if (transaction.Connection is { } transactionConnection)
		{
			return await FindAsync(transactionConnection, characterId, cancellationToken);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await FindAsync(connection, characterId, cancellationToken);
	}

	public Task SaveAsync(
		CharacterAppearanceCustomization customization,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(customization);
		return transaction.ExecuteAsync(async transactionCancellationToken =>
		{
			NpgsqlConnection connection = transaction.Connection
				?? throw new InvalidOperationException("Збереження зовнішності має виконуватися в PostgreSQL-транзакції.");
			CharacterAppearanceCustomizationModel model = CharacterAppearanceCustomizationModel.FromDomain(customization);
			_ = await connection.ExecuteAsync(new CommandDefinition(
				SaveSql,
				model,
				transaction.Transaction,
				cancellationToken: transactionCancellationToken));
		}, cancellationToken);
	}

	private async Task<CharacterAppearanceCustomization?> FindAsync(
		NpgsqlConnection connection,
		InventoryItemId characterId,
		CancellationToken cancellationToken)
	{
		CharacterAppearanceCustomizationModel? model = await connection.QuerySingleOrDefaultAsync<CharacterAppearanceCustomizationModel>(
			new CommandDefinition(
				SelectSql,
				new { CharacterId = characterId.Value },
				transaction.Transaction,
				cancellationToken: cancellationToken));
		return model?.ToDomain();
	}
}
