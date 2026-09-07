using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Persistence;

/// <summary>
/// PostgreSQL persistence конкретних екземплярів предметів.
/// </summary>
internal sealed class InventoryItemInstancePersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction) : InventoryItemInstanceRepository
{
	private const string SelectSql = """
		SELECT
			id AS Id,
			definition_id AS InventoryItemDefinitionId,
			quantity AS Quantity,
			status AS Status,
			created_by_operation_id AS CreatedByInventoryOperationId,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_item_instances
		WHERE id = @Id;
		""";

	private const string InsertSql = """
		INSERT INTO inventory_item_instances (
			definition_id,
			quantity,
			status,
			created_by_operation_id,
			created_at,
			updated_at
		)
		VALUES (
			@InventoryItemDefinitionId,
			@Quantity,
			@Status,
			@CreatedByInventoryOperationId,
			@CreatedAt,
			@UpdatedAt
		)
		RETURNING id;
		""";

	private const string UpdateSql = """
		UPDATE inventory_item_instances
		SET
			definition_id = @InventoryItemDefinitionId,
			quantity = @Quantity,
			status = @Status,
			updated_at = @UpdatedAt
		WHERE id = @Id
		RETURNING id;
		""";

	public override async Task<InventoryItemInstance?> FindByIdAsync(
		InventoryItemInstanceId id,
		CancellationToken cancellationToken = default)
	{
		InventoryItemInstanceModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<InventoryItemInstanceModel>(new CommandDefinition(
				SelectSql,
				new { Id = id.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<InventoryItemInstanceModel>(new CommandDefinition(
				SelectSql,
				new { Id = id.Value },
				cancellationToken: cancellationToken));
		}

		return model?.ToDomain();
	}

	public override Task<InventoryItemInstance> SaveAsync(
		InventoryItemInstance instance,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(instance);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(instance, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItemInstance> SaveInTransactionAsync(
		InventoryItemInstance instance,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження екземпляра предмета має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження екземпляра предмета має виконуватися в PostgreSQL-транзакції.");

		var parameters = new
		{
			InventoryItemDefinitionId = instance.InventoryItemDefinitionId.Value,
			instance.Quantity,
			instance.Status,
			CreatedByInventoryOperationId = instance.CreatedByInventoryOperationId.Value,
			instance.CreatedAt,
			instance.UpdatedAt
		};

		var id = instance.Id is null
			? await connection.QuerySingleAsync<long>(new CommandDefinition(
				InsertSql,
				parameters,
				transaction,
				cancellationToken: cancellationToken))
			: await connection.QuerySingleAsync<long>(new CommandDefinition(
				UpdateSql,
				new
				{
					Id = instance.Id.Value.Value,
					parameters.InventoryItemDefinitionId,
					parameters.Quantity,
					parameters.Status,
					parameters.UpdatedAt
				},
				transaction,
				cancellationToken: cancellationToken));

		return instance with { Id = new InventoryItemInstanceId(id) };
	}
}
