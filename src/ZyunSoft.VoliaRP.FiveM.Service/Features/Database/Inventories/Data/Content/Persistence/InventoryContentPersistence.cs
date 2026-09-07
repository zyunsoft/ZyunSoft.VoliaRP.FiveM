using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence;

/// <summary>
/// Зберігає розміщення предметів у конкретному інвентарі.
/// </summary>
internal static class InventoryContentPersistence
{
	private const string SelectSql = """
		SELECT
			item_instance_id AS InventoryItemInstanceId,
			slot_index AS SlotIndex,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_contents
		WHERE owner_type = @OwnerType
			AND owner_id = @OwnerId
			AND inventory_type = @Type
		ORDER BY slot_index;
		""";

	private const string DeleteSql = """
		DELETE FROM inventory_contents
		WHERE owner_type = @OwnerType
			AND owner_id = @OwnerId
			AND inventory_type = @Type;
		""";

	private const string InsertSql = """
		INSERT INTO inventory_contents (
			owner_type,
			owner_id,
			inventory_type,
			slot_index,
			item_instance_id,
			created_at,
			updated_at
		)
		VALUES (
			@OwnerType,
			@OwnerId,
			@Type,
			@SlotIndex,
			@InventoryItemInstanceId,
			@CreatedAt,
			@UpdatedAt
		);
		""";

	internal static async Task<IReadOnlyList<InventoryContentModel>> FindAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<InventoryContentModel>(new CommandDefinition(
			SelectSql,
			CreateInventoryParameters(id),
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal static async Task ReplaceAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		InventoryId id,
		IReadOnlyList<InventoryContentModel> contents,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);
		ArgumentNullException.ThrowIfNull(transaction);
		ArgumentNullException.ThrowIfNull(contents);

		_ = await connection.ExecuteAsync(new CommandDefinition(
			DeleteSql,
			CreateInventoryParameters(id),
			transaction,
			cancellationToken: cancellationToken));

		foreach (InventoryContentModel content in contents)
		{
			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertSql,
				new
				{
					OwnerType = (short)id.OwnerType,
					id.OwnerId,
					Type = (short)id.Type,
					content.InventoryItemInstanceId,
					content.SlotIndex,
					content.CreatedAt,
					content.UpdatedAt
				},
				transaction,
				cancellationToken: cancellationToken));
		}
	}

	private static object CreateInventoryParameters(InventoryId id)
	{
		return new
		{
			OwnerType = (short)id.OwnerType,
			id.OwnerId,
			Type = (short)id.Type
		};
	}
}
