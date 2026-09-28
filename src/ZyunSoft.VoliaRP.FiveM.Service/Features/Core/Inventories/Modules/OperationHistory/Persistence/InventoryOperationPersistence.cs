using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Persistence;

/// <summary>
/// Координує збереження операції, її складу та журналу переміщень.
/// </summary>
internal sealed class InventoryOperationPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction,
	InventoryOperationEntryStore entryStore,
	InventoryItemTransferStore transferStore) : InventoryOperationRepository
{
	private const string SelectSql = """
		SELECT
			id AS Id,
			type AS Type,
			source_type AS SourceType,
			source_id AS SourceId,
			actor_type AS ActorType,
			actor_id AS ActorId,
			created_at AS CreatedAt
		FROM inventory_operations
		WHERE id = @Id;
		""";

	private const string InsertSql = """
		INSERT INTO inventory_operations (
			id,
			type,
			source_type,
			source_id,
			actor_type,
			actor_id,
			created_at
		)
		VALUES (
			@Id,
			@Type,
			@SourceType,
			@SourceId,
			@ActorType,
			@ActorId,
			@CreatedAt
		);
		""";

	public override Task AppendEntryAsync(
		InventoryOperationEntry entry,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(entry);

		return AppendEntriesAsync([entry], cancellationToken);
	}

	public override Task AppendEntriesAsync(
		IReadOnlyList<InventoryOperationEntry> entries,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(entries);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => entryStore.InsertAsync(
				entries,
				transactionCancellationToken),
			cancellationToken);
	}

	public override Task AppendTransferAsync(
		InventoryItemTransfer transfer,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(transfer);

		return AppendTransfersAsync([transfer], cancellationToken);
	}

	public override Task AppendTransfersAsync(
		IReadOnlyList<InventoryItemTransfer> transfers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(transfers);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => transferStore.InsertAsync(
				transfers,
				transactionCancellationToken),
			cancellationToken);
	}

	public override async Task<InventoryOperation> GetByIdAsync(
		OperationId id,
		CancellationToken cancellationToken = default)
	{
		(InventoryOperationModel Model, IReadOnlyList<InventoryOperationEntryModel> Entries, IReadOnlyList<InventoryItemTransferModel> Transfers)? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await FindModelAsync(
				transactionConnection,
				postgreSqlTransaction.Transaction,
				id.Value,
				cancellationToken);
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await FindModelAsync(connection, null, id.Value, cancellationToken);
		}

		if (model is null)
		{
			throw new InventoryOperationRequiredException();
		}

		return model.Value.Model.ToDomain(model.Value.Entries, model.Value.Transfers);
	}

	public override Task<InventoryOperation> SaveAsync(
		InventoryOperation operation,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(operation, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperation> SaveInTransactionAsync(
		InventoryOperation operation,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження операції має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження операції має виконуватися в PostgreSQL-транзакції.");

		InventoryOperationModel model = InventoryOperationModel.FromDomain(operation);
		_ = await connection.ExecuteAsync(new CommandDefinition(
			InsertSql,
			model,
			transaction,
			cancellationToken: cancellationToken));

		await entryStore.InsertAsync(
			operation.Data.Entries,
			cancellationToken);

		await transferStore.InsertAsync(
			operation.Data.Transfers,
			cancellationToken);

		return operation;
	}

	private async Task<(InventoryOperationModel Model, IReadOnlyList<InventoryOperationEntryModel> Items, IReadOnlyList<InventoryItemTransferModel> Transfers)?> FindModelAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid id,
		CancellationToken cancellationToken)
	{
		InventoryOperationModel? model = await connection.QuerySingleOrDefaultAsync<InventoryOperationModel>(new CommandDefinition(
			SelectSql,
			new { Id = id },
			transaction,
			cancellationToken: cancellationToken));

		if (model is null)
		{
			return null;
		}

		IReadOnlyList<InventoryOperationEntryModel> entries = await entryStore.FindAsync(
			id,
			cancellationToken);
		IReadOnlyList<InventoryItemTransferModel> transfers = await transferStore.FindAsync(
			id,
			cancellationToken);

		return (model, entries, transfers);
	}
}
