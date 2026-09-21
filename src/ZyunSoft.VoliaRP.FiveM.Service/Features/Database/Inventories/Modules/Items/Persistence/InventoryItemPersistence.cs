using Dapper;

using Microsoft.Extensions.Options;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence;

/// <summary>
/// PostgreSQL persistence конкретних екземплярів предметів.
/// </summary>
internal sealed class InventoryItemPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemDefinitionStore definitionStore,
	PostgreSqlTransaction postgreSqlTransaction,
	IOptions<InventoryItemOwnershipOptions> ownershipOptions) : InventoryItemRepository
{
	private const string SelectSql = """
		SELECT
			id AS Id,
			definition_id AS DefinitionId,
			quantity AS Quantity,
			created_by_operation_id AS CreatedByOperationId,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_item_instances
		WHERE id = @Id;
		""";

	private const string SelectForUpdateSql = """
		SELECT
			id AS Id,
			definition_id AS DefinitionId,
			quantity AS Quantity,
			created_by_operation_id AS CreatedByOperationId,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_item_instances
		WHERE id = @Id
		FOR UPDATE;
		""";

	private const string ExistsForOwnerSql = """
		WITH RECURSIVE item_owners(item_instance_id, owner_type, owner_id, path) AS (
			SELECT
				item_instance_id,
				owner_type,
				owner_id,
				ARRAY[item_instance_id]::bigint[]
			FROM inventory_contents
			WHERE item_instance_id = @ItemInstanceId

			UNION ALL

			SELECT
				item_owners.item_instance_id,
				parent.owner_type,
				parent.owner_id,
				item_owners.path || parent.item_instance_id
			FROM item_owners
			INNER JOIN inventory_contents parent
				ON item_owners.owner_id = parent.item_instance_id
				AND item_owners.owner_type = ANY(@ItemOwnerTypes)
				AND NOT parent.item_instance_id = ANY(item_owners.path)
		)
		SELECT EXISTS (
			SELECT 1
			FROM item_owners
			WHERE owner_type = @OwnerType
				AND owner_id = @OwnerId);
		""";

	private const string SelectByInventoryAndTypeSql = """
		SELECT
			item.id AS Id,
			item.definition_id AS DefinitionId,
			item.quantity AS Quantity,
			item.created_by_operation_id AS CreatedByOperationId,
			item.created_at AS CreatedAt,
			item.updated_at AS UpdatedAt,
			definition.code AS DefinitionCode,
			definition.type AS DefinitionType,
			definition.unit_weight_grams AS DefinitionUnitWeightGrams,
			definition.is_stackable AS DefinitionIsStackable,
			definition.max_stack_quantity AS DefinitionMaxStackQuantity,
			definition.created_at AS DefinitionCreatedAt,
			definition.updated_at AS DefinitionUpdatedAt
		FROM inventory_contents content
		INNER JOIN inventory_item_instances item
			ON item.id = content.item_instance_id
		INNER JOIN inventory_item_definitions definition
			ON definition.id = item.definition_id
		WHERE content.owner_type = @OwnerType
			AND content.owner_id = @OwnerId
			AND content.inventory_type = @InventoryType
			AND definition.type = @ItemType
			AND (@IncludeRemoved OR item.quantity > 0)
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
			@DefinitionId,
			@Quantity,
			@CreatedByOperationId,
			@CreatedAt,
			@UpdatedAt
		)
		RETURNING id;
		""";

	private const string UpdateSql = """
		UPDATE inventory_item_instances
		SET
			definition_id = @DefinitionId,
			quantity = @Quantity,
			updated_at = @UpdatedAt
		WHERE id = @Id
		RETURNING id;
		""";

	public override async Task<InventoryItem> GetAsync(
		ItemInstanceId id,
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

		if (model is null)
		{
			throw new InventoryItemNotFoundException();
		}

		return await HydrateAsync(model, cancellationToken);
	}

	public override async Task<IReadOnlyList<InventoryItem>> FindByTypeAsync(
		InventoryId inventoryId,
		InventoryItemType type,
		bool includeRemoved,
		IReadOnlyCollection<string> definitionCodes,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(definitionCodes);

		DynamicParameters parameters = new();
		parameters.Add("OwnerType", inventoryId.OwnerType.Value);
		parameters.Add("OwnerId", inventoryId.OwnerId);
		parameters.Add("InventoryType", inventoryId.Type.Value);
		parameters.Add("ItemType", type.Value);
		parameters.Add("IncludeRemoved", includeRemoved);
		string[] definitionCodeArray = [.. definitionCodes];

		var sql = definitionCodeArray.Length == 0
			? $"{SelectByInventoryAndTypeSql}\nORDER BY content.slot_index;"
			: $"{SelectByInventoryAndTypeSql}\n\t\t\tAND definition.code IN ({string.Join(", ", definitionCodeArray.Select((_, index) => $"@DefinitionCode{index}"))})\n\t\tORDER BY content.slot_index;";

		for (var index = 0; index < definitionCodeArray.Length; index++)
		{
			parameters.Add($"DefinitionCode{index}", definitionCodeArray[index]);
		}

		IReadOnlyList<InventoryItemWithDefinitionModel> models;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			models = [.. await transactionConnection.QueryAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				sql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken))];
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			models = [.. await connection.QueryAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				sql,
				parameters,
				cancellationToken: cancellationToken))];
		}

		return [.. models.Select(static model => model.ToDomain())];
	}

	public override async Task<InventoryItem> GetForUpdateAsync(
		ItemInstanceId id,
		CancellationToken cancellationToken = default)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Пошук предмета з блокуванням має виконуватися в PostgreSQL-транзакції.");

		InventoryItemModel? model = await connection.QuerySingleOrDefaultAsync<InventoryItemModel>(new CommandDefinition(
			SelectForUpdateSql,
			new { Id = id.Value },
			postgreSqlTransaction.Transaction,
			cancellationToken: cancellationToken)) ?? throw new InventoryItemNotFoundException();
		return await HydrateAsync(model, cancellationToken);
	}

	public override async Task<bool> IsOwnedByAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		CancellationToken cancellationToken = default)
	{
		short[] itemOwnerTypes = [.. ownershipOptions.Value.OwnerTypeValues];
		var parameters = new
		{
			ItemInstanceId = itemInstanceId.Value,
			OwnerType = inventoryId.OwnerType.Value,
			inventoryId.OwnerId,
			ItemOwnerTypes = itemOwnerTypes
		};

		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			return await transactionConnection.QuerySingleAsync<bool>(new CommandDefinition(
				ExistsForOwnerSql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QuerySingleAsync<bool>(new CommandDefinition(
			ExistsForOwnerSql,
			parameters,
			cancellationToken: cancellationToken));
	}

	public override Task<InventoryItem> SaveAsync(
		InventoryItemData data,
		ItemInstanceId? id = null,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(data);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveCoreAsync(data, id, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItem> SaveCoreAsync(
		InventoryItemData data,
		ItemInstanceId? id,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження екземпляра предмета має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження екземпляра предмета має виконуватися в PostgreSQL-транзакції.");

		var parameters = new
		{
			DefinitionId = data.Definition.Id.Value,
			data.Quantity,
			CreatedByOperationId = data.CreatedByOperationId.Value,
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
					parameters.DefinitionId,
					parameters.Quantity,
					parameters.UpdatedAt
				},
				transaction,
				cancellationToken: cancellationToken));

		return new InventoryItem(new ItemInstanceId(savedId), data);
	}

	private async Task<InventoryItem> HydrateAsync(
		InventoryItemModel model,
		CancellationToken cancellationToken)
	{
		InventoryItemDefinition definition = await definitionStore.GetByIdAsync(
			model.DefinitionId,
			cancellationToken);

		return model.ToDomain(definition);
	}
}
