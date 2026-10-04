using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Owners;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Persistence;

/// <summary>
/// Зберігає предмети, їхнє поточне розміщення та історію операцій.
/// </summary>
internal sealed class InventoryItemPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: PostgreSqlPersistenceBase(dataSource, transaction), IInventoryItemRepository
{
	private const string UpsertInventorySql = """
		INSERT INTO inventories (
			owner_type,
			owner_key_primary,
			owner_key_secondary,
			type,
			maximum_item_count,
			maximum_weight_grams,
			created_at,
			updated_at
		)
		VALUES (
			@OwnerType,
			@OwnerKeyPrimary,
			@OwnerKeySecondary,
			@InventoryType,
			@MaximumItemCount,
			@MaximumWeightGrams,
			@Now,
			@Now
		)
		ON CONFLICT (owner_type, owner_key_primary, owner_key_secondary, type)
		DO UPDATE SET updated_at = EXCLUDED.updated_at
		RETURNING id;
		""";

	private const string InsertItemSql = """
		INSERT INTO inventory_items (type, own_weight_grams, weight_grams)
		VALUES (@ItemType, @OwnWeightGrams, @WeightGrams)
		RETURNING id;
		""";

	private const string InsertContentSql = """
		INSERT INTO inventory_contents (item_id, inventory_id, slot)
		VALUES (@ItemId, @InventoryId, @Slot);
		""";

	private const string FindInventoryCapacitySql = """
		SELECT
			maximum_item_count AS MaximumItemCount,
			maximum_weight_grams AS MaximumWeightGrams,
			current_weight_grams AS CurrentWeightGrams
		FROM inventories
		WHERE id = @InventoryId;
		""";

	private const string CountInventoryItemsSql = """
		SELECT COUNT(*)
		FROM inventory_contents
		WHERE inventory_id = @InventoryId;
		""";

	private const string ItemContainerExistsSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventory_items
			WHERE id = @ItemId
		);
		""";

	private const string ItemContainerInventoryExistsSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventories
			WHERE owner_type = @OwnerType
				AND owner_key_primary = @OwnerKeyPrimary
				AND owner_key_secondary = @OwnerKeySecondary
				AND type = @InventoryType
		);
		""";

	private const string ItemHasInventoriesSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventories
			WHERE owner_type = @ItemOwnerType
				AND owner_key_primary = @ItemId
				AND owner_key_secondary = 0
		);
		""";

	private const string ItemIsInsideContainerSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventory_contents contents
			INNER JOIN inventories inventory ON inventory.id = contents.inventory_id
			WHERE contents.item_id = @ItemId
				AND inventory.owner_type = @ItemOwnerType
		);
		""";

	private const string IsDestinationWithinItemSql = """
		WITH RECURSIVE container_ancestors AS (
			SELECT @DestinationOwnerId::bigint AS item_id
			UNION
			SELECT inventory.owner_key_primary
			FROM container_ancestors ancestor
			INNER JOIN inventory_contents contents ON contents.item_id = ancestor.item_id
			INNER JOIN inventories inventory ON inventory.id = contents.inventory_id
			WHERE inventory.owner_type = @ItemOwnerType
				AND inventory.owner_key_secondary = 0
		)
		SELECT EXISTS (
			SELECT 1
			FROM container_ancestors
			WHERE item_id = @ItemId
		);
		""";

	private const string AcquireContainerGraphLockSql = """
		SELECT pg_advisory_xact_lock(72623859790382856);
		""";

	private const string FindPlacementSql = """
		SELECT
			item.id AS ItemId,
			item.type AS ItemType,
			item.weight_grams AS WeightGrams,
			inventory.id AS InventoryRecordId,
			inventory.owner_type AS OwnerType,
			inventory.owner_key_primary AS OwnerKeyPrimary,
			inventory.owner_key_secondary AS OwnerKeySecondary,
			inventory.type AS InventoryType,
			contents.slot AS Slot
		FROM inventory_contents contents
		INNER JOIN inventory_items item ON item.id = contents.item_id
		INNER JOIN inventories inventory ON inventory.id = contents.inventory_id
		WHERE contents.item_id = @ItemId
		FOR UPDATE OF contents;
		""";

	private const string FindByInventorySql = """
		SELECT
			item.id AS ItemId,
			item.type AS ItemType,
			item.weight_grams AS WeightGrams,
			inventory.id AS InventoryRecordId,
			inventory.owner_type AS OwnerType,
			inventory.owner_key_primary AS OwnerKeyPrimary,
			inventory.owner_key_secondary AS OwnerKeySecondary,
			inventory.type AS InventoryType,
			contents.slot AS Slot
		FROM inventories inventory
		INNER JOIN inventory_contents contents ON contents.inventory_id = inventory.id
		INNER JOIN inventory_items item ON item.id = contents.item_id
		WHERE inventory.owner_type = @OwnerType
			AND inventory.owner_key_primary = @OwnerKeyPrimary
			AND inventory.owner_key_secondary = @OwnerKeySecondary
			AND inventory.type = @InventoryType
		ORDER BY contents.slot NULLS FIRST, item.id;
		""";

	private const string UpdateContentSql = """
		UPDATE inventory_contents
		SET inventory_id = @DestinationInventoryId,
			slot = @DestinationSlot,
			placed_at = @Now
		WHERE item_id = @ItemId
			AND inventory_id = @SourceInventoryId;
		""";

	private const string ClearContentSlotSql = """
		UPDATE inventory_contents
		SET slot = NULL,
			placed_at = @Now
		WHERE item_id = @ItemId
			AND inventory_id = @InventoryId
			AND slot = @ExpectedSlot;
		""";

	private const string SetContentSlotSql = """
		UPDATE inventory_contents
		SET slot = @Slot,
			placed_at = @Now
		WHERE item_id = @ItemId
			AND inventory_id = @InventoryId
			AND slot IS NULL;
		""";

	private const string UpdateSourceInventorySql = """
		UPDATE inventories
		SET updated_at = @Now
		WHERE id = @InventoryId;
		""";

	private const string InsertOperationSql = """
		INSERT INTO inventory_operations (
			type,
			source_type,
			source_key_primary,
			source_key_secondary,
			actor_type,
			actor_key_primary,
			actor_key_secondary,
			created_at
		)
		VALUES (
			@OperationType,
			@SourceType,
			@SourceKeyPrimary,
			@SourceKeySecondary,
			@ActorType,
			@ActorKeyPrimary,
			@ActorKeySecondary,
			@Now
		)
		RETURNING id;
		""";

	private const string InsertCreationEntrySql = """
		INSERT INTO inventory_operation_entries (
			operation_id,
			item_id,
			item_type,
			to_inventory_id,
			to_slot,
			to_weight_grams
		)
		VALUES (@OperationId, @ItemId, @ItemType, @InventoryId, @Slot, @WeightGrams);
		""";

	private const string InsertMovementEntrySql = """
		INSERT INTO inventory_operation_entries (
			operation_id,
			item_id,
			item_type,
			from_inventory_id,
			from_slot,
			from_weight_grams,
			to_inventory_id,
			to_slot,
			to_weight_grams
		)
		VALUES (
			@OperationId,
			@ItemId,
			@ItemType,
			@SourceInventoryId,
			@SourceSlot,
			@FromWeightGrams,
			@DestinationInventoryId,
			@DestinationSlot,
			@ToWeightGrams
		);
		""";

	private const string InsertWeightChangeEntrySql = """
		INSERT INTO inventory_operation_entries (
			operation_id,
			item_id,
			item_type,
			from_inventory_id,
			from_slot,
			from_weight_grams,
			to_inventory_id,
			to_slot,
			to_weight_grams
		)
		VALUES (
			@OperationId,
			@ItemId,
			@ItemType,
			@InventoryId,
			@Slot,
			@FromWeightGrams,
			@InventoryId,
			@Slot,
			@ToWeightGrams
		);
		""";

	private const string ApplyInventoryWeightDeltaSql = """
		UPDATE inventories
		SET current_weight_grams = current_weight_grams + @DeltaGrams,
			updated_at = @Now
		WHERE id = @InventoryId
			AND CASE
				WHEN @DeltaGrams >= 0
					THEN current_weight_grams <= 9223372036854775807 - @DeltaGrams
				ELSE current_weight_grams >= -@DeltaGrams
			END
		RETURNING current_weight_grams AS CurrentWeightGrams,
			maximum_weight_grams AS MaximumWeightGrams;
		""";

	private const string FindContainerWeightDataSql = """
		SELECT
			item.type AS ItemType,
			item.own_weight_grams AS OwnWeightGrams,
			item.weight_grams AS WeightGrams,
			contents.inventory_id AS InventoryRecordId,
			contents.slot AS Slot,
			parent_inventory.owner_type AS ParentOwnerType,
			parent_inventory.owner_key_primary AS ParentOwnerKeyPrimary,
			parent_inventory.owner_key_secondary AS ParentOwnerKeySecondary
		FROM inventory_items item
		INNER JOIN inventory_contents contents ON contents.item_id = item.id
		INNER JOIN inventories parent_inventory ON parent_inventory.id = contents.inventory_id
		WHERE item.id = @ItemId
		FOR UPDATE OF item, contents;
		""";

	private const string FindItemOwnedInventoriesWeightSql = """
		SELECT COALESCE(SUM(current_weight_grams), 0)::bigint
		FROM inventories
		WHERE owner_type = @ItemOwnerType
			AND owner_key_primary = @ItemId
			AND owner_key_secondary = 0;
		""";

	private const string UpdateItemWeightSql = """
		UPDATE inventory_items
		SET weight_grams = @WeightGrams
		WHERE id = @ItemId;
		""";

	public async Task<InventoryItemPlacement?> FindPlacementAsync(
		InventoryItemId itemId,
		CancellationToken cancellationToken = default)
	{
		if (itemId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		InventoryItemPlacementModel? model = await QuerySingleOrDefaultAsync<InventoryItemPlacementModel>(
			FindPlacementSql,
			new { ItemId = itemId.Value },
			cancellationToken);
		return model?.ToDomain();
	}

	public async Task LoadItemsAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		IReadOnlyList<InventoryItemPlacementModel> models = await QueryManyAsync<InventoryItemPlacementModel>(
			FindByInventorySql,
			new
			{
				OwnerType = inventory.Address.OwnerType.Value,
				OwnerKeyPrimary = inventory.Address.OwnerKey.PrimaryValue,
				OwnerKeySecondary = inventory.Address.OwnerKey.SecondaryValue,
				InventoryType = inventory.Address.InventoryType.Value
			},
			cancellationToken);
		inventory.LoadItems(models.Select(static model => model.ToDomain()));
	}

	public Task<InventoryItemPlacement> CreateAsync(
		InventoryItemType itemType,
		InventoryWeight ownWeight,
		Inventory inventory,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		context.EnsureValid();
		InventoryAddress address = inventory.Address;
		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			DateTimeOffset now = DateTimeOffset.UtcNow;

			await EnsureItemContainerExistsAsync(
				connection,
				databaseTransaction,
				address,
				transactionCancellationToken);
			await EnsureItemContainerInventoryExistsAsync(
				connection,
				databaseTransaction,
				address,
				transactionCancellationToken);
			if (address.OwnerType.Value == InventoryCodeValues.OwnerTypes.Item)
			{
				await AcquireContainerGraphLockAsync(
					connection,
					databaseTransaction,
					transactionCancellationToken);
			}

			InventoryWeight itemWeight = ownWeight;
			var inventoryId = await UpsertInventoryAsync(
				connection,
				databaseTransaction,
				address,
				inventory.MaximumItemCount,
				inventory.MaximumWeight,
				now,
				transactionCancellationToken);
			await EnsureInventoryHasCapacityAsync(
				connection,
				databaseTransaction,
				inventoryId,
				itemWeight,
				transactionCancellationToken);

			var itemId = await connection.QuerySingleAsync<long>(new CommandDefinition(
				InsertItemSql,
				new
				{
					ItemType = itemType.Value,
					OwnWeightGrams = ownWeight.Grams,
					WeightGrams = itemWeight.Grams
				},
				databaseTransaction,
				cancellationToken: transactionCancellationToken));

			try
			{
				_ = await connection.ExecuteAsync(new CommandDefinition(
					InsertContentSql,
					new
					{
						ItemId = itemId,
						InventoryId = inventoryId,
						Slot = slot?.Value
					},
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
			}
			catch (PostgresException exception)
				when (exception.SqlState == PostgresErrorCodes.UniqueViolation
					&& exception.ConstraintName == "ux_inventory_contents_inventory_slot")
			{
				throw new InventorySlotOccupiedException();
			}

			await ApplyInventoryWeightDeltaAsync(
				connection,
				databaseTransaction,
				inventoryId,
				itemWeight.Grams,
				now,
				transactionCancellationToken);
			IReadOnlyList<InventoryItemWeightChange> weightChanges = await RecalculateContainerAncestorsAsync(
				connection,
				databaseTransaction,
				[address],
				now,
				transactionCancellationToken);

			var operationId = await InsertOperationAsync(
				connection,
				databaseTransaction,
				context,
				InventoryOperationTypeCodes.ItemCreation,
				now,
				transactionCancellationToken);

			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertCreationEntrySql,
				new
				{
					OperationId = operationId,
					ItemId = itemId,
					ItemType = itemType.Value,
					InventoryId = inventoryId,
					Slot = slot?.Value,
					WeightGrams = itemWeight.Grams
				},
				databaseTransaction,
				cancellationToken: transactionCancellationToken));
			await InsertWeightChangesAsync(
				connection,
				databaseTransaction,
				operationId,
				weightChanges,
				transactionCancellationToken);

			return new InventoryItemPlacement(
				new InventoryItemId(itemId),
				itemType,
				address,
				slot,
				itemWeight);
		}, cancellationToken);
	}

	public Task MoveAsync(
		InventoryItemId itemId,
		Inventory sourceInventory,
		Inventory destinationInventory,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(sourceInventory);
		ArgumentNullException.ThrowIfNull(destinationInventory);
		context.EnsureValid();
		InventoryAddress inventory = destinationInventory.Address;
		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			if (await AffectsContainerGraphAsync(
				connection,
				databaseTransaction,
				itemId,
				inventory,
				transactionCancellationToken))
			{
				await AcquireContainerGraphLockAsync(
					connection,
					databaseTransaction,
					transactionCancellationToken);
			}

			InventoryItemPlacementModel source = await FindPlacementModelAsync(
				itemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();
			if (source.ToDomain().Inventory != sourceInventory.Address)
			{
				throw new InventoryItemSourceMismatchException();
			}

			if (source.OwnerType == inventory.OwnerType.Value
				&& source.OwnerKeyPrimary == inventory.OwnerKey.PrimaryValue
				&& source.OwnerKeySecondary == inventory.OwnerKey.SecondaryValue
				&& source.InventoryType == inventory.InventoryType.Value
				&& source.Slot == slot?.Value)
			{
				return;
			}

			if (source.OwnerType == InventoryCodeValues.OwnerTypes.Item
				|| inventory.OwnerType.Value == InventoryCodeValues.OwnerTypes.Item)
			{
				await EnsureNoContainerCycleAsync(
					connection,
					databaseTransaction,
					itemId,
					inventory,
					transactionCancellationToken);
			}
			await EnsureItemContainerExistsAsync(
				connection,
				databaseTransaction,
				inventory,
				transactionCancellationToken);
			await EnsureItemContainerInventoryExistsAsync(
				connection,
				databaseTransaction,
				inventory,
				transactionCancellationToken);

			DateTimeOffset now = DateTimeOffset.UtcNow;
			var destinationInventoryId = await UpsertInventoryAsync(
				connection,
				databaseTransaction,
				inventory,
				destinationInventory.MaximumItemCount,
				destinationInventory.MaximumWeight,
				now,
				transactionCancellationToken);
			if (source.InventoryRecordId != destinationInventoryId)
			{
				await EnsureInventoryHasCapacityAsync(
					connection,
					databaseTransaction,
					destinationInventoryId,
					new InventoryWeight(source.WeightGrams),
					transactionCancellationToken);
			}

			try
			{
				var affectedRows = await connection.ExecuteAsync(new CommandDefinition(
					UpdateContentSql,
					new
					{
						ItemId = itemId.Value,
						SourceInventoryId = source.InventoryRecordId,
						DestinationInventoryId = destinationInventoryId,
						DestinationSlot = slot?.Value,
						Now = now
					},
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
				if (affectedRows != 1)
				{
					throw new InventoryItemNotPlacedException();
				}
			}
			catch (PostgresException exception)
				when (exception.SqlState == PostgresErrorCodes.UniqueViolation
					&& exception.ConstraintName == "ux_inventory_contents_inventory_slot")
			{
				throw new InventorySlotOccupiedException();
			}

			if (source.InventoryRecordId != destinationInventoryId)
			{
				await ApplyInventoryWeightDeltaAsync(
					connection,
					databaseTransaction,
					source.InventoryRecordId,
					-source.WeightGrams,
					now,
					transactionCancellationToken);
				await ApplyInventoryWeightDeltaAsync(
					connection,
					databaseTransaction,
					destinationInventoryId,
					source.WeightGrams,
					now,
					transactionCancellationToken);
			}

			List<InventoryItemWeightChange> weightChanges = [];
			if (source.InventoryRecordId != destinationInventoryId)
			{
				weightChanges.AddRange(await RecalculateContainerAncestorsAsync(
					connection,
					databaseTransaction,
					[source.ToDomain().Inventory, inventory],
					now,
					transactionCancellationToken));
			}

			var operationId = await InsertOperationAsync(
				connection,
				databaseTransaction,
				context,
				InventoryOperationTypeCodes.ItemMovement,
				now,
				transactionCancellationToken);

			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertMovementEntrySql,
				new
				{
					OperationId = operationId,
					source.ItemId,
					source.ItemType,
					SourceInventoryId = source.InventoryRecordId,
					SourceSlot = source.Slot,
					FromWeightGrams = source.WeightGrams,
					DestinationInventoryId = destinationInventoryId,
					DestinationSlot = slot?.Value,
					ToWeightGrams = source.WeightGrams
				},
				databaseTransaction,
				cancellationToken: transactionCancellationToken));
			await InsertWeightChangesAsync(
				connection,
				databaseTransaction,
				operationId,
				weightChanges,
				transactionCancellationToken);
		}, cancellationToken);
	}

	public Task SwapAsync(
		InventoryItemId firstItemId,
		InventoryItemId secondItemId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			InventoryItemPlacementModel first = await FindPlacementModelAsync(
				firstItemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();
			InventoryItemPlacementModel second = await FindPlacementModelAsync(
				secondItemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();

			if (first.InventoryRecordId != second.InventoryRecordId
				|| first.Slot is not { } firstSlot
				|| second.Slot is not { } secondSlot
				|| firstSlot == secondSlot)
			{
				throw new InventoryItemsCannotBeSwappedException();
			}

			DateTimeOffset now = DateTimeOffset.UtcNow;
			try
			{
				var firstCleared = await connection.ExecuteAsync(new CommandDefinition(
					ClearContentSlotSql,
					new
					{
						first.ItemId,
						InventoryId = first.InventoryRecordId,
						ExpectedSlot = firstSlot,
						Now = now
					},
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
				if (firstCleared != 1)
				{
					throw new InventoryItemNotPlacedException();
				}

				var secondMoved = await connection.ExecuteAsync(new CommandDefinition(
					SetContentSlotSql,
					new
					{
						second.ItemId,
						InventoryId = second.InventoryRecordId,
						Slot = firstSlot,
						Now = now
					},
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
				if (secondMoved != 1)
				{
					throw new InventoryItemNotPlacedException();
				}

				var firstMoved = await connection.ExecuteAsync(new CommandDefinition(
					SetContentSlotSql,
					new
					{
						first.ItemId,
						InventoryId = first.InventoryRecordId,
						Slot = secondSlot,
						Now = now
					},
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
				if (firstMoved != 1)
				{
					throw new InventoryItemNotPlacedException();
				}
			}
			catch (PostgresException exception)
				when (exception.SqlState == PostgresErrorCodes.UniqueViolation
					&& exception.ConstraintName == "ux_inventory_contents_inventory_slot")
			{
				throw new InventorySlotOccupiedException();
			}

			_ = await connection.ExecuteAsync(new CommandDefinition(
				UpdateSourceInventorySql,
				new { InventoryId = first.InventoryRecordId, Now = now },
				databaseTransaction,
				cancellationToken: transactionCancellationToken));

			var operationId = await InsertOperationAsync(
				connection,
				databaseTransaction,
				context,
				InventoryOperationTypeCodes.ItemMovement,
				now,
				transactionCancellationToken);

			await InsertSwapEntryAsync(connection, databaseTransaction, operationId, first, secondSlot, transactionCancellationToken);
			await InsertSwapEntryAsync(connection, databaseTransaction, operationId, second, firstSlot, transactionCancellationToken);
		}, cancellationToken);
	}

	private static async Task InsertSwapEntryAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		long operationId,
		InventoryItemPlacementModel source,
		int destinationSlot,
		CancellationToken cancellationToken)
	{
		_ = await connection.ExecuteAsync(new CommandDefinition(
			InsertMovementEntrySql,
			new
			{
				OperationId = operationId,
				source.ItemId,
				source.ItemType,
				SourceInventoryId = source.InventoryRecordId,
				SourceSlot = source.Slot,
				FromWeightGrams = source.WeightGrams,
				DestinationInventoryId = source.InventoryRecordId,
				DestinationSlot = destinationSlot,
				ToWeightGrams = source.WeightGrams
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
	}

	private Task<InventoryItemPlacementModel?> FindPlacementModelAsync(
		InventoryItemId itemId,
		CancellationToken cancellationToken)
	{
		return QuerySingleOrDefaultAsync<InventoryItemPlacementModel>(
			FindPlacementSql,
			new { ItemId = itemId.Value },
			cancellationToken);
	}

	private static async Task<long> UpsertInventoryAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		InventoryAddress address,
		int? defaultMaximumItemCount,
		InventoryWeight? defaultMaximumWeight,
		DateTimeOffset now,
		CancellationToken cancellationToken)
	{
		return await connection.QuerySingleAsync<long>(new CommandDefinition(
			UpsertInventorySql,
			new
			{
				OwnerType = address.OwnerType.Value,
				OwnerKeyPrimary = address.OwnerKey.PrimaryValue,
				OwnerKeySecondary = address.OwnerKey.SecondaryValue,
				InventoryType = address.InventoryType.Value,
				MaximumItemCount = defaultMaximumItemCount,
				MaximumWeightGrams = defaultMaximumWeight?.Grams,
				Now = now
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
	}

	private static async Task EnsureInventoryHasCapacityAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		long inventoryId,
		InventoryWeight incomingWeight,
		CancellationToken cancellationToken)
	{
		InventoryCapacityModel capacity = await connection.QuerySingleAsync<InventoryCapacityModel>(new CommandDefinition(
			FindInventoryCapacitySql,
			new { InventoryId = inventoryId },
			databaseTransaction,
			cancellationToken: cancellationToken));
		if (capacity.MaximumItemCount is { } maximumItemCount)
		{
			var itemCount = await connection.QuerySingleAsync<long>(new CommandDefinition(
				CountInventoryItemsSql,
				new { InventoryId = inventoryId },
				databaseTransaction,
				cancellationToken: cancellationToken));
			if (itemCount >= maximumItemCount)
			{
				throw new InventoryFullException();
			}
		}

		if (capacity.MaximumWeightGrams is { } maximumWeightGrams
			&& (new InventoryWeight(capacity.CurrentWeightGrams) + incomingWeight).Grams > maximumWeightGrams)
		{
			throw new InventoryWeightLimitExceededException();
		}
	}

	private static async Task ApplyInventoryWeightDeltaAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		long inventoryId,
		long deltaGrams,
		DateTimeOffset now,
		CancellationToken cancellationToken)
	{
		InventoryWeightState? state = await connection.QuerySingleOrDefaultAsync<InventoryWeightState>(new CommandDefinition(
			ApplyInventoryWeightDeltaSql,
			new
			{
				InventoryId = inventoryId,
				DeltaGrams = deltaGrams,
				Now = now
			},
			databaseTransaction,
			cancellationToken: cancellationToken)) ?? throw new InventoryWeightInvalidException();
		if (state.MaximumWeightGrams is { } maximumWeightGrams
			&& state.CurrentWeightGrams > maximumWeightGrams)
		{
			throw new InventoryWeightLimitExceededException();
		}
	}

	private async Task<IReadOnlyList<InventoryItemWeightChange>> RecalculateContainerAncestorsAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		IEnumerable<InventoryAddress> changedInventories,
		DateTimeOffset now,
		CancellationToken cancellationToken)
	{
		Dictionary<long, ContainerWeightModel> containers = [];
		foreach (InventoryAddress changedInventory in changedInventories)
		{
			if (changedInventory.OwnerType.Value != InventoryCodeValues.OwnerTypes.Item)
			{
				continue;
			}

			if (!changedInventory.OwnerKey.TryGetSingleId(out var itemId))
			{
				throw new InventoryItemContainerOwnerKeyInvalidException();
			}

			HashSet<long> visitedPath = [];
			while (true)
			{
				if (!visitedPath.Add(itemId))
				{
					throw new InventoryItemContainerCycleException();
				}

				if (!containers.TryGetValue(itemId, out ContainerWeightModel? container))
				{
					container = await connection.QuerySingleOrDefaultAsync<ContainerWeightModel>(new CommandDefinition(
						FindContainerWeightDataSql,
						new { ItemId = itemId },
						databaseTransaction,
						cancellationToken: cancellationToken))
						?? throw new InventoryItemContainerNotFoundException();

					if (container.ParentOwnerType == InventoryCodeValues.OwnerTypes.Item)
					{
						if (container.ParentOwnerKeySecondary != 0 || container.ParentOwnerKeyPrimary <= 0)
						{
							throw new InventoryItemContainerOwnerKeyInvalidException();
						}

						container.ParentItemId = container.ParentOwnerKeyPrimary;
					}

					containers.Add(itemId, container);
				}

				if (container.ParentItemId is not { } parentItemId)
				{
					break;
				}

				itemId = parentItemId;
			}
		}

		if (containers.Count == 0)
		{
			return [];
		}

		Dictionary<long, int> pendingChildCounts = containers.Keys.ToDictionary(static itemId => itemId, static _ => 0);
		foreach (ContainerWeightModel container in containers.Values)
		{
			if (container.ParentItemId is { } parentItemId && pendingChildCounts.TryGetValue(parentItemId, out var value))
			{
				pendingChildCounts[parentItemId] = ++value;
			}
		}

		Queue<long> readyContainers = new(pendingChildCounts
			.Where(static container => container.Value == 0)
			.Select(static container => container.Key));
		List<InventoryItemWeightChange> changes = [];
		var processedContainerCount = 0;
		while (readyContainers.TryDequeue(out var itemId))
		{
			processedContainerCount++;
			ContainerWeightModel container = containers[itemId];
			var contentsWeightGrams = await connection.QuerySingleAsync<long>(new CommandDefinition(
				FindItemOwnedInventoriesWeightSql,
				new
				{
					ItemOwnerType = InventoryCodeValues.OwnerTypes.Item,
					ItemId = itemId
				},
				databaseTransaction,
				cancellationToken: cancellationToken));
			InventoryWeight oldWeight = new(container.WeightGrams);
			InventoryWeight newWeight = new InventoryWeight(container.OwnWeightGrams)
				+ new InventoryWeight(contentsWeightGrams);
			if (newWeight != oldWeight)
			{
				_ = await connection.ExecuteAsync(new CommandDefinition(
					UpdateItemWeightSql,
					new { ItemId = itemId, WeightGrams = newWeight.Grams },
					databaseTransaction,
					cancellationToken: cancellationToken));

				await ApplyInventoryWeightDeltaAsync(
					connection,
					databaseTransaction,
					container.InventoryRecordId,
					newWeight.Grams - oldWeight.Grams,
					now,
					cancellationToken);
				changes.Add(new InventoryItemWeightChange(
					new InventoryItemId(itemId),
					container.ItemType,
					container.InventoryRecordId,
					container.Slot,
					oldWeight.Grams,
					newWeight.Grams));
			}

			if (container.ParentItemId is { } parentItemId
				&& pendingChildCounts.ContainsKey(parentItemId))
			{
				var remainingChildren = --pendingChildCounts[parentItemId];
				if (remainingChildren == 0)
				{
					readyContainers.Enqueue(parentItemId);
				}
			}
		}

		if (processedContainerCount != containers.Count)
		{
			throw new InventoryItemContainerCycleException();
		}

		return changes;
	}

	private static async Task InsertWeightChangesAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		long operationId,
		IEnumerable<InventoryItemWeightChange> changes,
		CancellationToken cancellationToken)
	{
		foreach (InventoryItemWeightChange change in changes)
		{
			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertWeightChangeEntrySql,
				new
				{
					OperationId = operationId,
					ItemId = change.ItemId.Value,
					change.ItemType,
					InventoryId = change.InventoryRecordId,
					change.Slot,
					change.FromWeightGrams,
					change.ToWeightGrams
				},
				databaseTransaction,
				cancellationToken: cancellationToken));
		}
	}

	private static async Task EnsureNoContainerCycleAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		InventoryItemId itemId,
		InventoryAddress destination,
		CancellationToken cancellationToken)
	{
		if (destination.OwnerType.Value != InventoryCodeValues.OwnerTypes.Item)
		{
			return;
		}

		if (!destination.OwnerKey.TryGetSingleId(out var destinationOwnerId))
		{
			throw new InventoryItemContainerOwnerKeyInvalidException();
		}

		var destinationIsInsideItem = await connection.QuerySingleAsync<bool>(new CommandDefinition(
			IsDestinationWithinItemSql,
			new
			{
				ItemId = itemId.Value,
				DestinationOwnerId = destinationOwnerId,
				ItemOwnerType = InventoryCodeValues.OwnerTypes.Item
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
		if (destinationIsInsideItem)
		{
			throw new InventoryItemContainerCycleException();
		}
	}

	private static async Task AcquireContainerGraphLockAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		CancellationToken cancellationToken)
	{
		_ = await connection.ExecuteScalarAsync<long>(new CommandDefinition(
			AcquireContainerGraphLockSql,
			transaction: databaseTransaction,
			cancellationToken: cancellationToken));
	}

	private static async Task<bool> AffectsContainerGraphAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		InventoryItemId itemId,
		InventoryAddress destination,
		CancellationToken cancellationToken)
	{
		if (destination.OwnerType.Value == InventoryCodeValues.OwnerTypes.Item)
		{
			return true;
		}

		var itemHasInventories = await connection.QuerySingleAsync<bool>(new CommandDefinition(
			ItemHasInventoriesSql,
			new
			{
				ItemOwnerType = InventoryCodeValues.OwnerTypes.Item,
				ItemId = itemId.Value
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
		if (itemHasInventories)
		{
			return true;
		}

		return await connection.QuerySingleAsync<bool>(new CommandDefinition(
			ItemIsInsideContainerSql,
			new
			{
				ItemOwnerType = InventoryCodeValues.OwnerTypes.Item,
				ItemId = itemId.Value
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
	}

	private static async Task EnsureItemContainerExistsAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		InventoryAddress address,
		CancellationToken cancellationToken)
	{
		if (address.OwnerType.Value != InventoryCodeValues.OwnerTypes.Item)
		{
			return;
		}

		if (!address.OwnerKey.TryGetSingleId(out var ownerItemId))
		{
			throw new InventoryItemContainerOwnerKeyInvalidException();
		}

		var itemExists = await connection.QuerySingleAsync<bool>(new CommandDefinition(
			ItemContainerExistsSql,
			new { ItemId = ownerItemId },
			databaseTransaction,
			cancellationToken: cancellationToken));
		if (!itemExists)
		{
			throw new InventoryItemContainerNotFoundException();
		}
	}

	private static async Task EnsureItemContainerInventoryExistsAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		InventoryAddress address,
		CancellationToken cancellationToken)
	{
		if (address.OwnerType.Value != InventoryCodeValues.OwnerTypes.Item)
		{
			return;
		}

		var inventoryExists = await connection.QuerySingleAsync<bool>(new CommandDefinition(
			ItemContainerInventoryExistsSql,
			new
			{
				OwnerType = address.OwnerType.Value,
				OwnerKeyPrimary = address.OwnerKey.PrimaryValue,
				OwnerKeySecondary = address.OwnerKey.SecondaryValue,
				InventoryType = address.InventoryType.Value
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
		if (!inventoryExists)
		{
			throw new InventoryItemContainerInventoryNotFoundException();
		}
	}

	private static async Task<long> InsertOperationAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction databaseTransaction,
		InventoryOperationContext context,
		int operationType,
		DateTimeOffset now,
		CancellationToken cancellationToken)
	{
		return await connection.QuerySingleAsync<long>(new CommandDefinition(
			InsertOperationSql,
			new
			{
				OperationType = operationType,
				context.SourceType,
				SourceKeyPrimary = context.SourceKey.PrimaryValue,
				SourceKeySecondary = context.SourceKey.SecondaryValue,
				context.ActorType,
				ActorKeyPrimary = context.ActorKey.PrimaryValue,
				ActorKeySecondary = context.ActorKey.SecondaryValue,
				Now = now
			},
			databaseTransaction,
			cancellationToken: cancellationToken));
	}

	private sealed class InventoryItemPlacementModel
	{
		public long ItemId { get; init; }
		public int ItemType { get; init; }
		public long WeightGrams { get; init; }
		public long InventoryRecordId { get; init; }
		public int OwnerType { get; init; }
		public long OwnerKeyPrimary { get; init; }
		public long OwnerKeySecondary { get; init; }
		public int InventoryType { get; init; }
		public int? Slot { get; init; }

		internal InventoryAddress ToInventoryAddress()
		{
			InventoryEntityKey ownerKey = OwnerKeySecondary == 0
				? InventoryEntityKey.FromId(OwnerKeyPrimary)
				: InventoryEntityKey.FromComposite(OwnerKeyPrimary, OwnerKeySecondary);

			return new InventoryAddress(
				new InventoryOwnerType(OwnerType),
				ownerKey,
				new InventoryType(InventoryType));
		}

		internal InventoryItemPlacement ToDomain()
		{
			return new InventoryItemPlacement(
				new InventoryItemId(ItemId),
				new InventoryItemType(ItemType),
				ToInventoryAddress(),
				Slot is { } slot ? new InventorySlot(slot) : null,
				new InventoryWeight(WeightGrams));
		}
	}

	private sealed class InventoryCapacityModel
	{
		public int? MaximumItemCount { get; init; }
		public long? MaximumWeightGrams { get; init; }
		public long CurrentWeightGrams { get; init; }
	}

	private sealed class InventoryWeightState
	{
		public long CurrentWeightGrams { get; init; }
		public long? MaximumWeightGrams { get; init; }
	}

	private sealed class ContainerWeightModel
	{
		public int ItemType { get; init; }
		public long OwnWeightGrams { get; init; }
		public long WeightGrams { get; init; }
		public long InventoryRecordId { get; init; }
		public int? Slot { get; init; }
		public int ParentOwnerType { get; init; }
		public long ParentOwnerKeyPrimary { get; init; }
		public long ParentOwnerKeySecondary { get; init; }
		public long? ParentItemId { get; set; }
	}

	private sealed record InventoryItemWeightChange(
		InventoryItemId ItemId,
		int ItemType,
		long InventoryRecordId,
		int? Slot,
		long FromWeightGrams,
		long ToWeightGrams);
}
