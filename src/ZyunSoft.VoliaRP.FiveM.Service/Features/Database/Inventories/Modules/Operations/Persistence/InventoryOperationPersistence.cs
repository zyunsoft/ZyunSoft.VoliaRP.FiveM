using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Item.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfer.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Persistence;

/// <summary>
/// Координує збереження операції, її складу та журналу переміщень.
/// </summary>
internal sealed class ItemOperationPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction) : ItemOperationRepository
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
		FROM item_operations
		WHERE id = @Id;
		""";

	private const string InsertSql = """
		INSERT INTO item_operations (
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

	public override async Task<ItemOperation?> FindByIdAsync(
		ItemOperationId id,
		CancellationToken cancellationToken = default)
	{
		(ItemOperationModel Model, IReadOnlyList<ItemOperationItemModel> Items, IReadOnlyList<ItemTransferModel> Transfers)? model;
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

		return model?.Model.ToDomain(model.Value.Items, model.Value.Transfers);
	}

	public override Task<ItemOperation> SaveAsync(
		ItemOperation operation,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(operation, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<ItemOperation> SaveInTransactionAsync(
		ItemOperation operation,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження операції має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження операції має виконуватися в PostgreSQL-транзакції.");

		ItemOperationModel model = ItemOperationModel.FromDomain(operation);
		_ = await connection.ExecuteAsync(new CommandDefinition(
			InsertSql,
			model,
			transaction,
			cancellationToken: cancellationToken));

		await ItemOperationItemPersistence.InsertAsync(
			connection,
			transaction,
			operation.Items,
			cancellationToken);

		await ItemTransferPersistence.InsertAsync(
			connection,
			transaction,
			operation.Transfers,
			cancellationToken);

		return operation;
	}

	private static async Task<(ItemOperationModel Model, IReadOnlyList<ItemOperationItemModel> Items, IReadOnlyList<ItemTransferModel> Transfers)?> FindModelAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		Guid id,
		CancellationToken cancellationToken)
	{
		ItemOperationModel? model = await connection.QuerySingleOrDefaultAsync<ItemOperationModel>(new CommandDefinition(
			SelectSql,
			new { Id = id },
			transaction,
			cancellationToken: cancellationToken));

		if (model is null)
		{
			return null;
		}

		IReadOnlyList<ItemOperationItemModel> items = await ItemOperationItemPersistence.FindAsync(
			connection,
			transaction,
			id,
			cancellationToken);
		IReadOnlyList<ItemTransferModel> transfers = await ItemTransferPersistence.FindAsync(
			connection,
			transaction,
			id,
			cancellationToken);

		return (model, items, transfers);
	}
}
