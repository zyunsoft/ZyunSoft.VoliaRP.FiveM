using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence;

/// <summary>
/// PostgreSQL persistence конкретних екземплярів предметів.
/// </summary>
internal sealed class InventoryItemPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemDefinitionPersistence definitionPersistence,
	PostgreSqlTransaction postgreSqlTransaction) : InventoryItemRepository
{
	public override Task<InventoryItemDefinition?> FindDefinitionByIdAsync(
		InventoryItemDefinitionId id,
		CancellationToken cancellationToken = default)
	{
		return definitionPersistence.FindByIdAsync(id, cancellationToken);
	}

	public override Task<InventoryItemDefinition?> FindDefinitionByCodeAsync(
		string code,
		CancellationToken cancellationToken = default)
	{
		return definitionPersistence.FindByCodeAsync(code, cancellationToken);
	}

	public override Task<InventoryItemDefinition> SaveDefinitionAsync(
		string code,
		InventoryItemType type,
		long unitWeightGrams,
		bool isStackable,
		int maxStackQuantity,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt,
		InventoryItemDefinitionId? id = null,
		CancellationToken cancellationToken = default)
	{
		return definitionPersistence.SaveAsync(
			code,
			type,
			unitWeightGrams,
			isStackable,
			maxStackQuantity,
			createdAt,
			updatedAt,
			id,
			cancellationToken);
	}

	private const string SelectSql = """
		SELECT
			id AS Id,
			definition_id AS InventoryItemDefinitionId,
			quantity AS Quantity,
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
			created_by_operation_id,
			created_at,
			updated_at
		)
		VALUES (
			@InventoryItemDefinitionId,
			@Quantity,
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
			updated_at = @UpdatedAt
		WHERE id = @Id
		RETURNING id;
		""";

	public override async Task<InventoryItem?> FindByIdAsync(
		InventoryItemInstanceId id,
		CancellationToken cancellationToken = default)
	{
		InventoryItemModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<InventoryItemModel>(new CommandDefinition(
				SelectSql,
				new { Id = id.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<InventoryItemModel>(new CommandDefinition(
				SelectSql,
				new { Id = id.Value },
				cancellationToken: cancellationToken));
		}

		return model?.ToDomain();
	}

	public override Task<InventoryItem> SaveAsync(
		InventoryItemData data,
		InventoryItemInstanceId? id = null,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(data);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(data, id, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItem> SaveInTransactionAsync(
		InventoryItemData data,
		InventoryItemInstanceId? id,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження екземпляра предмета має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження екземпляра предмета має виконуватися в PostgreSQL-транзакції.");

		var parameters = new
		{
			InventoryItemDefinitionId = data.InventoryItemDefinitionId.Value,
			data.Quantity,
			CreatedByInventoryOperationId = data.CreatedByInventoryOperationId.Value,
			data.CreatedAt,
			data.UpdatedAt
		};

		var savedId = id is null
			? await connection.QuerySingleAsync<long>(new CommandDefinition(
				InsertSql,
				parameters,
				transaction,
				cancellationToken: cancellationToken))
			: await connection.QuerySingleAsync<long>(new CommandDefinition(
				UpdateSql,
				new
				{
					Id = id.Value.Value,
					parameters.InventoryItemDefinitionId,
					parameters.Quantity,
					parameters.UpdatedAt
				},
				transaction,
				cancellationToken: cancellationToken));

		return new InventoryItem(new InventoryItemInstanceId(savedId), data);
	}
}
