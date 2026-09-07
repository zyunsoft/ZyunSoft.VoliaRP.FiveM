using Dapper;

using Npgsql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Item.Persistence;

/// <summary>
/// Зберігає склад операції над предметами.
/// </summary>
internal static class ItemOperationItemPersistence
{
	private const string SelectSql = """
		SELECT
			operation_id AS OperationId,
			item_instance_id AS ItemInstanceId,
			direction AS Direction,
			quantity AS Quantity,
			created_at AS CreatedAt
		FROM item_operation_items
		WHERE operation_id = @OperationId
		ORDER BY created_at;
		""";

	private const string InsertSql = """
		INSERT INTO item_operation_items (
			operation_id,
			item_instance_id,
			direction,
			quantity,
			created_at
		)
		VALUES (
			@OperationId,
			@ItemInstanceId,
			@Direction,
			@Quantity,
			@CreatedAt
		);
		""";

	internal static async Task<IReadOnlyList<ItemOperationItemModel>> FindAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid operationId,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<ItemOperationItemModel>(new CommandDefinition(
			SelectSql,
			new { OperationId = operationId },
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal static async Task InsertAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		IReadOnlyList<ItemOperationItem> items,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);
		ArgumentNullException.ThrowIfNull(transaction);
		ArgumentNullException.ThrowIfNull(items);

		foreach (ItemOperationItem item in items)
		{
			ItemOperationItemModel model = ItemOperationItemModel.FromDomain(item);
			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertSql,
				model,
				transaction,
				cancellationToken: cancellationToken));
		}
	}
}
