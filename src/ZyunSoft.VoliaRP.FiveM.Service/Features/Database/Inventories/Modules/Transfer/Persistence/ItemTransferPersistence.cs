using Dapper;

using Npgsql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfer.Persistence;

/// <summary>
/// Зберігає незмінний журнал переміщень предметів.
/// </summary>
internal static class ItemTransferPersistence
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
		FROM item_transfers
		WHERE operation_id = @OperationId
		ORDER BY created_at;
		""";

	private const string InsertSql = """
		INSERT INTO item_transfers (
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
		VALUES (
			@Id,
			@OperationId,
			@ItemInstanceId,
			@Quantity,
			@FromOwnerType,
			@FromOwnerId,
			@FromInventoryType,
			@ToOwnerType,
			@ToOwnerId,
			@ToInventoryType,
			@Reason,
			@CreatedAt
		);
		""";

	internal static async Task<IReadOnlyList<ItemTransferModel>> FindAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid operationId,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<ItemTransferModel>(new CommandDefinition(
			SelectSql,
			new { OperationId = operationId },
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal static async Task InsertAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		IReadOnlyList<ItemTransfer> transfers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);
		ArgumentNullException.ThrowIfNull(transaction);
		ArgumentNullException.ThrowIfNull(transfers);

		foreach (ItemTransfer transfer in transfers)
		{
			ItemTransferModel model = ItemTransferModel.FromDomain(transfer);
			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertSql,
				model,
				transaction,
				cancellationToken: cancellationToken));
		}
	}

}
