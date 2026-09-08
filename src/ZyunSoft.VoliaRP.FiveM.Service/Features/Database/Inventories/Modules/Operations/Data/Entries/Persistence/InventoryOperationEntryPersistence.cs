using Dapper;

using Npgsql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries.Persistence;

/// <summary>
/// Зберігає склад операції над предметами.
/// </summary>
internal static class InventoryOperationEntryPersistence
{
	private const string SelectSql = """
		SELECT
			operation_id AS InventoryOperationId,
			item_instance_id AS InventoryItemInstanceId,
			direction AS Direction,
			quantity AS Quantity,
			created_at AS CreatedAt
		FROM inventory_operation_entries
		WHERE operation_id = @InventoryOperationId
		ORDER BY created_at;
		""";

	private const string InsertSql = """
		INSERT INTO inventory_operation_entries (
			operation_id,
			item_instance_id,
			direction,
			quantity,
			created_at
		)
		VALUES (
			@InventoryOperationId,
			@InventoryItemInstanceId,
			@Direction,
			@Quantity,
			@CreatedAt
		);
		""";

	internal static async Task<IReadOnlyList<InventoryOperationEntryModel>> FindAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid operationId,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<InventoryOperationEntryModel>(new CommandDefinition(
			SelectSql,
			new { InventoryOperationId = operationId },
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal static async Task InsertAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		IReadOnlyList<InventoryOperationEntry> items,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);
		ArgumentNullException.ThrowIfNull(transaction);
		ArgumentNullException.ThrowIfNull(items);

		foreach (InventoryOperationEntry item in items)
		{
			InventoryOperationEntryModel model = InventoryOperationEntryModel.FromDomain(item);
			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertSql,
				model,
				transaction,
				cancellationToken: cancellationToken));
		}
	}
}
