using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers.Persistence;

/// <summary>
/// Зберігає дані переміщень у межах операції.
/// </summary>
internal sealed class InventoryItemTransferStore(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction)
{
	private const string SelectSql = """
		SELECT
			id AS Id,
			operation_id AS OperationId,
			item_instance_id AS ItemInstanceId,
			quantity AS Quantity,
			from_owner_type AS FromOwnerType,
			from_owner_id AS FromOwnerId,
			from_inventory_type AS FromInventoryType,
			to_owner_type AS ToOwnerType,
			to_owner_id AS ToOwnerId,
			to_inventory_type AS ToInventoryType,
			reason AS Reason,
			created_at AS CreatedAt
		FROM inventory_item_transfers
		WHERE operation_id = @OperationId
		ORDER BY created_at;
		""";

	internal async Task<IReadOnlyList<InventoryItemTransferModel>> FindAsync(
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

	private static async Task<IReadOnlyList<InventoryItemTransferModel>> FindAsyncInConnection(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid operationId,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<InventoryItemTransferModel>(new CommandDefinition(
			SelectSql,
			new { OperationId = operationId },
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal async Task InsertAsync(
		IReadOnlyList<InventoryItemTransfer> transfers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(transfers);

		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження переміщень предметів має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження переміщень предметів має виконуватися в PostgreSQL-транзакції.");

		await InsertInTransactionAsync(connection, transaction, transfers, cancellationToken);
	}

	private static async Task InsertInTransactionAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		IReadOnlyList<InventoryItemTransfer> transfers,
		CancellationToken cancellationToken)
	{
		if (transfers.Count == 0)
		{
			return;
		}

		List<string> values = [];
		DynamicParameters parameters = new();
		for (var index = 0; index < transfers.Count; index++)
		{
			InventoryItemTransferModel model = InventoryItemTransferModel.FromDomain(transfers[index]);
			values.Add($"(@Id{index}, @OperationId{index}, @ItemInstanceId{index}, @Quantity{index}, @FromOwnerType{index}, @FromOwnerId{index}, @FromInventoryType{index}, @ToOwnerType{index}, @ToOwnerId{index}, @ToInventoryType{index}, @Reason{index}, @CreatedAt{index})");
			parameters.Add($"Id{index}", model.Id);
			parameters.Add($"OperationId{index}", model.OperationId);
			parameters.Add($"ItemInstanceId{index}", model.ItemInstanceId);
			parameters.Add($"Quantity{index}", model.Quantity);
			parameters.Add($"FromOwnerType{index}", model.FromOwnerType);
			parameters.Add($"FromOwnerId{index}", model.FromOwnerId);
			parameters.Add($"FromInventoryType{index}", model.FromInventoryType);
			parameters.Add($"ToOwnerType{index}", model.ToOwnerType);
			parameters.Add($"ToOwnerId{index}", model.ToOwnerId);
			parameters.Add($"ToInventoryType{index}", model.ToInventoryType);
			parameters.Add($"Reason{index}", model.Reason);
			parameters.Add($"CreatedAt{index}", model.CreatedAt);
		}

		var sql = $"""
			INSERT INTO inventory_item_transfers (
				id,
				operation_id,
				item_instance_id,
				quantity,
				from_owner_type,
				from_owner_id,
				from_inventory_type,
				to_owner_type,
				to_owner_id,
				to_inventory_type,
				reason,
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
