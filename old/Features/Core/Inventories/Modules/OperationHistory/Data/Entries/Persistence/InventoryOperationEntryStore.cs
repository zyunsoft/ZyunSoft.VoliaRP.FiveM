using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries.Persistence;

/// <summary>
/// Зберігає склад операції над предметами.
/// </summary>
internal sealed class InventoryOperationEntryStore(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction)
{
	private const string SelectSql = """
		SELECT
			operation_id AS OperationId,
			item_instance_id AS ItemInstanceId,
			owner_type AS OwnerType,
			owner_id AS OwnerId,
			inventory_type AS InventoryType,
			direction AS Direction,
			reason AS Reason,
			quantity AS Quantity,
			created_at AS CreatedAt
		FROM inventory_operation_entries
		WHERE operation_id = @OperationId
		ORDER BY created_at;
		""";

	internal async Task<IReadOnlyList<InventoryOperationEntryModel>> FindAsync(
		Guid operationId,
		CancellationToken cancellationToken = default)
	{
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			return await FindAsyncInConnection(
				transactionConnection,
				postgreSqlTransaction.Transaction,
				operationId,
				cancellationToken);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await FindAsyncInConnection(connection, null, operationId, cancellationToken);
	}

	private static async Task<IReadOnlyList<InventoryOperationEntryModel>> FindAsyncInConnection(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid operationId,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<InventoryOperationEntryModel>(new CommandDefinition(
			SelectSql,
			new { OperationId = operationId },
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal async Task InsertAsync(
		IReadOnlyList<InventoryOperationEntry> items,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(items);

		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження записів операції має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження записів операції має виконуватися в PostgreSQL-транзакції.");

		await InsertInTransactionAsync(connection, transaction, items, cancellationToken);
	}

	private static async Task InsertInTransactionAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		IReadOnlyList<InventoryOperationEntry> items,
		CancellationToken cancellationToken)
	{

		if (items.Count == 0)
		{
			return;
		}

		List<string> values = [];
		DynamicParameters parameters = new();
		for (var index = 0; index < items.Count; index++)
		{
			InventoryOperationEntryModel model = InventoryOperationEntryModel.FromDomain(items[index]);
			values.Add($"(@OperationId{index}, @ItemInstanceId{index}, @OwnerType{index}, @OwnerId{index}, @InventoryType{index}, @Direction{index}, @Reason{index}, @Quantity{index}, @CreatedAt{index})");
			parameters.Add($"OperationId{index}", model.OperationId);
			parameters.Add($"ItemInstanceId{index}", model.ItemInstanceId);
			parameters.Add($"OwnerType{index}", model.OwnerType);
			parameters.Add($"OwnerId{index}", model.OwnerId);
			parameters.Add($"InventoryType{index}", model.InventoryType);
			parameters.Add($"Direction{index}", model.Direction);
			parameters.Add($"Reason{index}", model.Reason);
			parameters.Add($"Quantity{index}", model.Quantity);
			parameters.Add($"CreatedAt{index}", model.CreatedAt);
		}

		var sql = $"""
			INSERT INTO inventory_operation_entries (
				operation_id,
				item_instance_id,
				owner_type,
				owner_id,
				inventory_type,
				direction,
				reason,
				quantity,
				created_at
			)
			VALUES {string.Join(",\n", values)};
			""";

		_ = await connection.ExecuteAsync(new CommandDefinition(
			sql,
			parameters,
			transaction,
			cancellationToken: cancellationToken));
	}
}
