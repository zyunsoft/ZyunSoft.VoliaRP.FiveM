using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence;

/// <summary>
/// PostgreSQL persistence конкретних екземплярів предметів.
/// </summary>
internal sealed class InventoryItemPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemDefinitionStore definitionStore,
	PostgreSqlTransaction postgreSqlTransaction) : InventoryItemRepository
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

	private const string SelectByIdsSql = """
		SELECT
			item.id AS ItemId,
			item.definition_id AS DefinitionId,
			item.quantity AS Quantity,
			item.created_by_operation_id AS CreatedByOperationId,
			item.created_at AS ItemCreatedAt,
			item.updated_at AS ItemUpdatedAt,
			definition.code AS DefinitionCode,
			definition.type AS DefinitionType,
			definition.unit_weight_grams AS DefinitionUnitWeightGrams,
			definition.is_stackable AS DefinitionIsStackable,
			definition.max_stack_quantity AS DefinitionMaxStackQuantity,
			definition.created_at AS DefinitionCreatedAt,
			definition.updated_at AS DefinitionUpdatedAt
		FROM inventory_item_instances item
		INNER JOIN inventory_item_definitions definition
			ON definition.id = item.definition_id
		WHERE item.id = ANY(@Ids)
		ORDER BY item.id;
		""";

	private const string SelectByInventoryAndTypeSql = """
		SELECT
			item.id AS ItemId,
			item.definition_id AS DefinitionId,
			item.quantity AS Quantity,
			item.created_by_operation_id AS CreatedByOperationId,
			item.created_at AS ItemCreatedAt,
			item.updated_at AS ItemUpdatedAt,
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
		ORDER BY content.slot_index;
		""";

	private const string SelectAtSlotSql = """
		SELECT
			item.id AS ItemId,
			item.definition_id AS DefinitionId,
			item.quantity AS Quantity,
			item.created_by_operation_id AS CreatedByOperationId,
			item.created_at AS ItemCreatedAt,
			item.updated_at AS ItemUpdatedAt,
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
			AND content.slot_index = @SlotIndex
			AND item.quantity > 0;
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

	public override async Task<IReadOnlyList<InventoryItem>> GetByIdsAsync(
		IReadOnlyCollection<ItemInstanceId> ids,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ids);
		if (ids.Count == 0)
		{
			return [];
		}

		long[] itemIds = [.. ids.Select(static id => id.Value).Distinct()];
		IReadOnlyList<InventoryItemWithDefinitionModel> models;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			models = [.. await transactionConnection.QueryAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				SelectByIdsSql,
				new { Ids = itemIds },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken))];
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			models = [.. await connection.QueryAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				SelectByIdsSql,
				new { Ids = itemIds },
				cancellationToken: cancellationToken))];
		}

		return [.. models.Select(static model => model.ToDomain())];
	}

	public override async Task<IReadOnlyList<InventoryItem>> FindByTypeAsync(
		InventoryId inventoryId,
		InventoryItemType type,
		CancellationToken cancellationToken = default)
	{
		var parameters = new
		{
			OwnerType = (short)inventoryId.OwnerType,
			inventoryId.OwnerId,
			InventoryType = (short)inventoryId.Type,
			ItemType = (short)type
		};

		IReadOnlyList<InventoryItemWithDefinitionModel> models;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			models = [.. await transactionConnection.QueryAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				SelectByInventoryAndTypeSql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken))];
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			models = [.. await connection.QueryAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				SelectByInventoryAndTypeSql,
				parameters,
				cancellationToken: cancellationToken))];
		}

		return [.. models.Select(static model => model.ToDomain())];
	}

	public override async Task<InventoryItem?> FindAtSlotAsync(
		InventoryId inventoryId,
		int slotIndex,
		CancellationToken cancellationToken = default)
	{
		var parameters = new
		{
			OwnerType = (short)inventoryId.OwnerType,
			inventoryId.OwnerId,
			InventoryType = (short)inventoryId.Type,
			SlotIndex = slotIndex
		};

		InventoryItemWithDefinitionModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				SelectAtSlotSql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<InventoryItemWithDefinitionModel>(new CommandDefinition(
				SelectAtSlotSql,
				parameters,
				cancellationToken: cancellationToken));
		}

		return model?.ToDomain();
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

	public override Task<InventoryItem> SaveAsync(
		InventoryItemData data,
		ItemInstanceId? id = null,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(data);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(data, id, transactionCancellationToken),
			cancellationToken);
	}

	internal override async Task<InventoryItem> SaveAsync(
		string definitionCode,
		int quantity,
		InventoryOperation creationOperation,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(definitionCode);
		ArgumentNullException.ThrowIfNull(creationOperation);

		InventoryItemDefinition definition = await definitionStore.GetByCodeAsync(
			definitionCode,
			cancellationToken);

		return await SaveAsync(
			InventoryItemData.CreateFromOperation(definition, quantity, creationOperation),
			cancellationToken: cancellationToken);
	}

	private async Task<InventoryItem> SaveInTransactionAsync(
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

	private sealed class InventoryItemWithDefinitionModel
	{
		public required long ItemId { get; init; }

		public required long DefinitionId { get; init; }

		public required int Quantity { get; init; }

		public required Guid CreatedByOperationId { get; init; }

		public required DateTimeOffset ItemCreatedAt { get; init; }

		public required DateTimeOffset ItemUpdatedAt { get; init; }

		public required string DefinitionCode { get; init; }

		public required short DefinitionType { get; init; }

		public required long DefinitionUnitWeightGrams { get; init; }

		public required bool DefinitionIsStackable { get; init; }

		public required int DefinitionMaxStackQuantity { get; init; }

		public required DateTimeOffset DefinitionCreatedAt { get; init; }

		public required DateTimeOffset DefinitionUpdatedAt { get; init; }

		internal InventoryItem ToDomain()
		{
			InventoryItemDefinition definition = new(
				new InventoryItemDefinitionId(DefinitionId),
				DefinitionCode,
				(InventoryItemType)DefinitionType,
				DefinitionUnitWeightGrams,
				DefinitionIsStackable,
				DefinitionMaxStackQuantity,
				DefinitionCreatedAt,
				DefinitionUpdatedAt);

			return new InventoryItem(
				new ItemInstanceId(ItemId),
				new InventoryItemData(
					definition,
					Quantity,
					new OperationId(CreatedByOperationId),
					ItemCreatedAt,
					ItemUpdatedAt));
		}
	}
}
