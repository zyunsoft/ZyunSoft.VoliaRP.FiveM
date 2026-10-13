using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;

/// <summary>
/// Базовий PostgreSQL-персіст предметів, інвентарів, їхнього вмісту та історії операцій.
/// Дані конкретних предметів зберігають персісти відповідних фіч.
/// </summary>
internal abstract class InventoryPersistenceBase(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: PostgreSqlPersistenceBase(dataSource, transaction)
{
	private const string SaveItemsSql = """
		INSERT INTO inventory_items (id, quantity)
		SELECT item_id, quantity
		FROM unnest(@ItemIds::uuid[], @Quantities::integer[])
			AS items(item_id, quantity)
		ON CONFLICT (id) DO UPDATE
		SET quantity = EXCLUDED.quantity
		WHERE inventory_items.quantity IS DISTINCT FROM EXCLUDED.quantity
		RETURNING id;
		""";

	private const string InsertOperationSql = """
		INSERT INTO inventory_operations (
			type,
			source_type,
			source_id,
			actor_type,
			actor_id
		)
		VALUES (
			@Type,
			@SourceType,
			@SourceId,
			@ActorType,
			@ActorId
		)
		RETURNING id;
		""";

	private const string InsertOperationItemsSql = """
		INSERT INTO inventory_operation_items (
			operation_id,
			item_id,
			from_inventory_id,
			from_slot,
			from_quantity,
			from_weight_grams,
			to_inventory_id,
			to_slot,
			to_quantity,
			to_weight_grams
		)
		SELECT
			@OperationId,
			item_id,
			from_inventory_id,
			from_slot,
			from_quantity,
			from_weight_grams,
			to_inventory_id,
			to_slot,
			to_quantity,
			to_weight_grams
		FROM unnest(
			@ItemIds::uuid[],
			@FromInventoryIds::uuid[],
			@FromSlots::integer[],
			@FromQuantities::integer[],
			@FromWeightGrams::bigint[],
			@ToInventoryIds::uuid[],
			@ToSlots::integer[],
			@ToQuantities::integer[],
			@ToWeightGrams::bigint[]
		) AS changes(
			item_id,
			from_inventory_id,
			from_slot,
			from_quantity,
			from_weight_grams,
			to_inventory_id,
			to_slot,
			to_quantity,
			to_weight_grams
		);
		""";

	private const string FindContentsSql = """
		SELECT
			contents.slot AS Slot,
			contents.item_id AS ItemId,
			items.quantity AS Quantity
		FROM inventory_contents AS contents
		INNER JOIN inventory_items AS items
			ON items.id = contents.item_id
		WHERE contents.inventory_id = @InventoryId
		ORDER BY contents.slot;
		""";

	private const string SaveInventorySql = """
		INSERT INTO inventories (id, owner_type, revision)
		VALUES (@Id, @OwnerType, 1)
		ON CONFLICT (id) DO UPDATE
		SET revision = inventories.revision + 1
		WHERE inventories.owner_type = EXCLUDED.owner_type
			AND inventories.revision = @ExpectedRevision
		RETURNING id AS Id, owner_type AS OwnerType, revision AS Revision;
		""";

	private const string FindInventoryRevisionSql = """
		SELECT owner_type AS OwnerType, revision AS Revision
		FROM inventories
		WHERE id = @Id;
		""";

	private const string DeleteInventoryItemsSql = """
		DELETE FROM inventory_items AS items
		WHERE items.id = ANY(@ItemIds::uuid[])
			AND NOT EXISTS (
				SELECT 1
				FROM inventory_contents AS contents
				WHERE contents.inventory_id = items.id
			);
		""";

	private const string DeleteInventoryTreeItemsSql = """
		WITH RECURSIVE nested_items (item_id) AS (
			SELECT item_id
			FROM inventory_contents
			WHERE inventory_id = @InventoryId

			UNION

			SELECT contents.item_id
			FROM inventory_contents AS contents
			INNER JOIN nested_items AS parent_items
				ON contents.inventory_id = parent_items.item_id
		)
		DELETE FROM inventory_items
		WHERE id IN (SELECT item_id FROM nested_items);
		""";

	private const string HasInventoryContentsSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventory_contents
			WHERE inventory_id = ANY(@ItemIds::uuid[])
		);
		""";

	private const string LockDeletedInventoriesSql = """
		SELECT id
		FROM inventories
		WHERE id = ANY(@ItemIds::uuid[])
		ORDER BY id
		FOR UPDATE;
		""";

	private const string LockDeletedItemsSql = """
		SELECT id
		FROM inventory_items
		WHERE id = ANY(@ItemIds::uuid[])
		ORDER BY id
		FOR UPDATE;
		""";

	private const string HasItemPlacementsSql = """
		SELECT EXISTS (
			SELECT 1
			FROM inventory_contents
			WHERE item_id = ANY(@ItemIds::uuid[])
		);
		""";

	private const string FindRootInventoryOwnerSql = """
		WITH RECURSIVE inventory_chain (inventory_id, depth, visited_inventory_ids) AS (
			SELECT @InventoryId, 0, ARRAY[@InventoryId]::uuid[]

			UNION ALL

			SELECT contents.inventory_id,
				inventory_chain.depth + 1,
				inventory_chain.visited_inventory_ids || contents.inventory_id
			FROM inventory_chain
			INNER JOIN inventory_contents AS contents
				ON contents.item_id = inventory_chain.inventory_id
			WHERE NOT contents.inventory_id = ANY(inventory_chain.visited_inventory_ids)
		)
		SELECT
			inventory_chain.inventory_id AS InventoryId,
			inventories.owner_type AS OwnerType
		FROM inventory_chain
		INNER JOIN inventories
			ON inventories.id = inventory_chain.inventory_id
		ORDER BY inventory_chain.depth DESC
		LIMIT 1;
		""";

	private const string DeleteContentsSql = """
		DELETE FROM inventory_contents
		WHERE inventory_id = @InventoryId;
		""";

	private const string InsertContentsSql = """
		INSERT INTO inventory_contents (inventory_id, slot, item_id)
		VALUES (@InventoryId, @Slot, @ItemId);
		""";

	/// <summary>
	/// Зберігає спільний ідентифікатор і кількість предметів. Вага береться з шаблону.
	/// </summary>
	private async Task<Guid[]> SaveItemsAsync(
		InventoryItem[] items,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(items);

		if (items.Length == 0)
		{
			return [];
		}

		InventoryItem[] orderedItems = [.. items.OrderBy(static item => item.Id)];
		Guid[] itemIds = new Guid[orderedItems.Length];
		var quantities = new int[orderedItems.Length];
		for (var index = 0; index < orderedItems.Length; index++)
		{
			InventoryItem item = orderedItems[index];
			itemIds[index] = item.Id;
			quantities[index] = item.Quantity;
		}

		return await ExecuteInTransactionAsync<Guid[]>(
			async (connection, databaseTransaction, transactionCancellationToken) =>
			{
				IEnumerable<Guid> savedItemIds = await connection.QueryAsync<Guid>(new CommandDefinition(
					SaveItemsSql,
					new { ItemIds = itemIds, Quantities = quantities },
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
				return [.. savedItemIds];
			},
			cancellationToken);
	}

	/// <summary>
	/// Записує одну дію та всі зміни предметів атомарно в поточній одиниці роботи.
	/// Джерело й актор зберігаються в заголовку, а попередні та нові місця предметів — в рядках історії.
	/// </summary>
	protected Task SaveOperationAsync(
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(changes);
		context.EnsureValid();
		if (changes.Count == 0)
		{
			return Task.CompletedTask;
		}

		InventoryOperationItemChange[] itemChanges = [.. changes];
		Guid[] itemIds = new Guid[itemChanges.Length];
		Guid?[] fromInventoryIds = new Guid?[itemChanges.Length];
		var fromSlots = new int?[itemChanges.Length];
		var fromQuantities = new int?[itemChanges.Length];
		var fromWeightGrams = new long?[itemChanges.Length];
		Guid?[] toInventoryIds = new Guid?[itemChanges.Length];
		var toSlots = new int?[itemChanges.Length];
		var toQuantities = new int?[itemChanges.Length];
		var toWeightGrams = new long?[itemChanges.Length];
		HashSet<Guid> seenItemIds = [];

		for (var index = 0; index < itemChanges.Length; index++)
		{
			InventoryOperationItemChange change = itemChanges[index];
			change.EnsureValid();
			if (!seenItemIds.Add(change.ItemId))
			{
				throw new InventoryOperationItemChangeInvalidException();
			}

			itemIds[index] = change.ItemId;
			fromInventoryIds[index] = change.FromInventoryId;
			fromSlots[index] = change.FromSlot;
			fromQuantities[index] = change.FromQuantity;
			fromWeightGrams[index] = change.FromWeight?.Grams;
			toInventoryIds[index] = change.ToInventoryId;
			toSlots[index] = change.ToSlot;
			toQuantities[index] = change.ToQuantity;
			toWeightGrams[index] = change.ToWeight?.Grams;
		}

		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			var operationId = await connection.QuerySingleAsync<long>(new CommandDefinition(
				InsertOperationSql,
				new
				{
					context.Type,
					SourceType = context.Source.Type,
					SourceId = context.Source.Id,
					ActorType = context.Actor.Type,
					ActorId = context.Actor.Id
				},
				databaseTransaction,
				cancellationToken: transactionCancellationToken));

			_ = await connection.ExecuteAsync(new CommandDefinition(
				InsertOperationItemsSql,
				new
				{
					OperationId = operationId,
					ItemIds = itemIds,
					FromInventoryIds = fromInventoryIds,
					FromSlots = fromSlots,
					FromQuantities = fromQuantities,
					FromWeightGrams = fromWeightGrams,
					ToInventoryIds = toInventoryIds,
					ToSlots = toSlots,
					ToQuantities = toQuantities,
					ToWeightGrams = toWeightGrams
				},
				databaseTransaction,
				cancellationToken: transactionCancellationToken));
		}, cancellationToken);
	}

	/// <summary>
	/// Зберігає інвентарі та пов'язану дію історії в межах однієї транзакції.
	/// </summary>
	protected Task SaveInventoriesAndOperationAsync(
		IReadOnlyCollection<Inventory> inventories,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventories);
		ArgumentNullException.ThrowIfNull(changes);
		if (inventories.Count == 0 || changes.Count == 0)
		{
			throw new InventoryOperationItemChangeInvalidException();
		}
		EnsureChangesMatchInventories(inventories, changes);
		Guid[] deletedItemIds = [.. changes
			.Where(static change => change.ToInventoryId is null)
			.Select(static change => change.ItemId)];

		return ExecuteInTransactionAsync(async (_, _, transactionCancellationToken) =>
		{
			await SaveAffectedInventoriesAsync(
				EnumerateAffectedInventories(inventories),
				transactionCancellationToken);

			await SaveOperationAsync(context, changes, transactionCancellationToken);
			if (deletedItemIds.Length > 0)
			{
				await DeleteInventoryItemsAsync(deletedItemIds, transactionCancellationToken);
			}
		}, cancellationToken);
	}

	private static void EnsureChangesMatchInventories(
		IReadOnlyCollection<Inventory> inventories,
		IReadOnlyCollection<InventoryOperationItemChange> changes)
	{
		Dictionary<Guid, Inventory> changedInventories = [];
		foreach (Inventory inventory in inventories)
		{
			ArgumentNullException.ThrowIfNull(inventory);
			if (changedInventories.TryGetValue(inventory.Id, out Inventory? existing))
			{
				if (!ReferenceEquals(existing, inventory))
				{
					throw new InventoryItemAlreadyPlacedException();
				}
				continue;
			}

			changedInventories.Add(inventory.Id, inventory);
		}

		foreach (InventoryOperationItemChange change in changes)
		{
			change.EnsureValid();
			if (change.FromInventoryId is { } fromInventoryId
				&& !changedInventories.ContainsKey(fromInventoryId))
			{
				throw new InventoryOperationItemChangeInvalidException();
			}

			if (change.ToInventoryId is { } toInventoryId)
			{
				if (!changedInventories.TryGetValue(toInventoryId, out Inventory? toInventory)
					|| toInventory.GetItem(change.ToSlot!.Value) is not { } item
					|| item.Id != change.ItemId
					|| item.Quantity != change.ToQuantity
					|| item.Weight != change.ToWeight)
				{
					throw new InventoryOperationItemChangeInvalidException();
				}
			}

			if (change.FromInventoryId is { } sourceInventoryId
				&& (change.ToInventoryId != sourceInventoryId || change.ToSlot != change.FromSlot)
				&& changedInventories[sourceInventoryId].GetItem(change.FromSlot!.Value)?.Id == change.ItemId)
			{
				throw new InventoryOperationItemChangeInvalidException();
			}
		}
	}

	/// <summary>
	/// Зберігає змінений інвентар, його батьківські контейнери та нові вкладені інвентарі.
	/// Наявні незмінені дочірні інвентарі не оновлюються.
	/// </summary>
	protected Task SaveInventoryAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		return ExecuteInTransactionAsync(
			async (_, _, transactionCancellationToken) =>
			{
				await SaveAffectedInventoriesAsync(
					EnumerateAffectedInventories([inventory]),
					transactionCancellationToken);
			},
			cancellationToken);
	}

	private async Task SaveAffectedInventoriesAsync(
		IReadOnlyList<InventoryToSave> inventories,
		CancellationToken cancellationToken)
	{
		Dictionary<Guid, InventoryItem> itemsById = [];
		foreach (InventoryToSave entry in inventories)
		{
			AddItem(entry.Inventory);
			foreach (InventoryItem item in entry.Inventory.Items.Values)
			{
				AddItem(item);
			}
		}

		Guid[] changedItemIds = await SaveItemsAsync([.. itemsById.Values], cancellationToken);
		HashSet<Guid> changedItemIdSet = [.. changedItemIds];
		foreach (InventoryToSave entry in inventories)
		{
			var itemStateChanged = changedItemIdSet.Contains(entry.Inventory.Id)
				|| entry.Inventory.Items.Values.Any(item => changedItemIdSet.Contains(item.Id));
			if (entry.SaveContents || entry.Inventory.Revision == 0 || itemStateChanged)
			{
				await SaveInventoryRecordAsync(entry.Inventory, entry.SaveContents, cancellationToken);
			}
		}

		void AddItem(InventoryItem item)
		{
			if (itemsById.TryGetValue(item.Id, out InventoryItem? existing))
			{
				if (!ReferenceEquals(existing, item))
				{
					throw new InventoryItemAlreadyPlacedException();
				}
				return;
			}

			itemsById.Add(item.Id, item);
		}
	}

	/// <summary>
	/// Відновлює предмети та вкладені інвентарі за їхніми ідентифікаторами.
	/// Делегат фічі створює конкретний тип предмета з його власної таблиці.
	/// </summary>
	protected Task LoadInventoryTreeAsync(
		Inventory inventory,
		Func<Guid, int, CancellationToken, Task<InventoryItem>> resolveItemAsync,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		ArgumentNullException.ThrowIfNull(resolveItemAsync);
		return LoadInventoryTreeAsync(inventory, resolveItemAsync, [], cancellationToken);
	}

	private static IReadOnlyList<InventoryToSave> EnumerateAffectedInventories(
		IReadOnlyCollection<Inventory> changedInventories)
	{
		Dictionary<Guid, InventoryToSave> affectedInventories = [];
		foreach (Inventory changedInventory in changedInventories)
		{
			ArgumentNullException.ThrowIfNull(changedInventory);

			for (Inventory? current = changedInventory; current is not null; current = current.ParentInventory)
			{
				AddAffectedInventory(current, ReferenceEquals(current, changedInventory));
			}

			AddNewDescendantInventories(changedInventory);
		}

		return [.. affectedInventories.Values.OrderBy(static entry => entry.Inventory.Id)];

		void AddAffectedInventory(Inventory inventory, bool saveContents)
		{
			if (affectedInventories.TryGetValue(inventory.Id, out InventoryToSave existing))
			{
				if (saveContents && !existing.SaveContents)
				{
					affectedInventories[inventory.Id] = existing with { SaveContents = true };
				}
				return;
			}

			affectedInventories.Add(inventory.Id, new(inventory, saveContents));
		}

		void AddNewDescendantInventories(Inventory inventory)
		{
			foreach (Inventory nestedInventory in inventory.Items.Values.OfType<Inventory>())
			{
				if (nestedInventory.Revision != 0)
				{
					continue;
				}

				if (affectedInventories.ContainsKey(nestedInventory.Id))
				{
					continue;
				}

				AddAffectedInventory(nestedInventory, saveContents: true);
				AddNewDescendantInventories(nestedInventory);
			}
		}
	}

	private async Task LoadInventoryTreeAsync(
		Inventory inventory,
		Func<Guid, int, CancellationToken, Task<InventoryItem>> resolveItemAsync,
		HashSet<Guid> loadedInventoryIds,
		CancellationToken cancellationToken)
	{
		if (inventory.AreContentsLoaded)
		{
			return;
		}
		if (!loadedInventoryIds.Add(inventory.Id))
		{
			throw new InventoryItemContainerCycleException();
		}

		InventoryRevisionRow? state = await QuerySingleOrDefaultAsync<InventoryRevisionRow>(
			FindInventoryRevisionSql,
			new { inventory.Id },
			cancellationToken) ?? throw new InvalidOperationException("Не знайдено збережений інвентар для відновлення.");
		if (state.OwnerType != inventory.OwnerType)
		{
			throw new InventoryOwnerTypeConflictException();
		}

		inventory.MarkPersisted(state.Revision);
		IReadOnlyList<(int Slot, Guid ItemId, int Quantity)> contents = await GetContentsAsync(
			inventory.Id,
			cancellationToken);
		foreach ((var slot, Guid itemId, var quantity) in contents)
		{
			InventoryItem item = await resolveItemAsync(itemId, quantity, cancellationToken);
			if (item.Id != itemId || item.Quantity != quantity)
			{
				throw new InvalidOperationException("Відновлений предмет не відповідає спільному запису інвентаря.");
			}

			_ = inventory.PlaceItem(slot, item);
			if (item is Inventory nestedInventory)
			{
				await LoadInventoryTreeAsync(
					nestedInventory,
					resolveItemAsync,
					loadedInventoryIds,
					cancellationToken);
			}
		}
		inventory.MarkContentsLoaded();
	}

	private async Task DeleteInventoryItemsAsync(
		Guid[] itemIds,
		CancellationToken cancellationToken)
	{
		if (itemIds.Length == 0)
		{
			return;
		}

		if (itemIds.Any(static id => id == Guid.Empty) || itemIds.Distinct().Count() != itemIds.Length)
		{
			throw new InventoryOperationItemChangeInvalidException();
		}

		_ = await QueryManyAsync<Guid>(
			LockDeletedItemsSql,
			new { ItemIds = itemIds },
			cancellationToken);
		_ = await QueryManyAsync<Guid>(
			LockDeletedInventoriesSql,
			new { ItemIds = itemIds },
			cancellationToken);
		if (await QuerySingleAsync<bool>(
			HasInventoryContentsSql,
			new { ItemIds = itemIds },
			cancellationToken))
		{
			throw new InventoryItemContainerNotEmptyException();
		}
		if (await QuerySingleAsync<bool>(
			HasItemPlacementsSql,
			new { ItemIds = itemIds },
			cancellationToken))
		{
			throw new InventoryItemAlreadyPlacedException();
		}

		var deletedCount = await ExecuteAsync(
			DeleteInventoryItemsSql,
			new { ItemIds = itemIds },
			cancellationToken);
		if (deletedCount != itemIds.Length)
		{
			throw new InvalidOperationException("Не всі предмети для вилучення мають спільний запис у базі даних.");
		}
	}

	/// <summary>
	/// Завантажує ідентифікатори та кількість предметів за номерами слотів.
	/// Персіст фічі відновлює предмети за їхніми ідентифікаторами.
	/// </summary>
	protected async Task<IReadOnlyList<(int Slot, Guid ItemId, int Quantity)>> GetContentsAsync(
		Guid inventoryId,
		CancellationToken cancellationToken = default)
	{
		IReadOnlyList<InventoryContentRow> rows = await QueryManyAsync<InventoryContentRow>(
			FindContentsSql,
			new { InventoryId = inventoryId },
			cancellationToken);

		return [.. rows.Select(static row => (row.Slot, row.ItemId, row.Quantity))];
	}

	/// <summary>
	/// Підіймається від заданого інвентаря через предмети-контейнери до найвищого власника.
	/// Повернутий ідентифікатор інвентаря є ключем для пошуку сутності у таблиці, визначеній типом власника.
	/// </summary>
	protected async Task<(Guid InventoryId, short OwnerType)?> GetRootInventoryOwnerAsync(
		Guid inventoryId,
		CancellationToken cancellationToken = default)
	{
		if (inventoryId == Guid.Empty)
		{
			throw new InventoryItemIdInvalidException();
		}

		RootInventoryOwnerRow? owner = await QuerySingleOrDefaultAsync<RootInventoryOwnerRow>(
			FindRootInventoryOwnerSql,
			new { InventoryId = inventoryId },
			cancellationToken);

		return owner is null ? null : (owner.InventoryId, owner.OwnerType);
	}

	/// <summary>
	/// Видаляє дочірні предмети всього дерева перед видаленням кореневого власника.
	/// Історія операцій залишається незалежною від поточного стану предметів.
	/// </summary>
	protected Task DeleteInventoryTreeItemsAsync(
		Guid inventoryId,
		CancellationToken cancellationToken = default)
	{
		if (inventoryId == Guid.Empty)
		{
			throw new ArgumentException("Ідентифікатор інвентаря не може бути порожнім.", nameof(inventoryId));
		}

		return ExecuteAsync(DeleteInventoryTreeItemsSql, new { InventoryId = inventoryId }, cancellationToken);
	}

	/// <summary>
	/// Зберігає інвентар, його безпосередні предмети та їхнє розміщення.
	/// Вкладені інвентарі зберігаються окремо в тій самій одиниці роботи.
	/// </summary>
	private async Task SaveInventoryRecordAsync(
		Inventory inventory,
		bool saveContents,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);

		InventoryContentRow[] contents = saveContents
			? [.. inventory.Items.Select(item => new InventoryContentRow
			{
				InventoryId = inventory.Id,
				Slot = item.Key,
				ItemId = item.Value.Id
			})]
			: [];

		try
		{
			await ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
			{
				InventoryRevisionRow? savedInventory = await connection.QuerySingleOrDefaultAsync<InventoryRevisionRow>(new CommandDefinition(
					SaveInventorySql,
					new
					{
						inventory.Id,
						inventory.OwnerType,
						ExpectedRevision = inventory.Revision
					},
					databaseTransaction,
					cancellationToken: transactionCancellationToken));
				if (savedInventory is null)
				{
					InventoryRevisionRow? currentInventory = await connection.QuerySingleOrDefaultAsync<InventoryRevisionRow>(new CommandDefinition(
						FindInventoryRevisionSql,
						new { inventory.Id },
						databaseTransaction,
						cancellationToken: transactionCancellationToken));
					if (currentInventory is not null && currentInventory.OwnerType != inventory.OwnerType)
					{
						throw new InventoryOwnerTypeConflictException();
					}

					throw new InventoryConcurrencyException();
				}

				// Наступне збереження цього самого агрегата може відбутися в межах
				// поточної UnitOfWork, тому його ревізія має оновитися до наступного SQL-запиту.
				inventory.MarkPersisted(savedInventory.Revision);

				if (saveContents)
				{
					_ = await connection.ExecuteAsync(new CommandDefinition(
						DeleteContentsSql,
						new { InventoryId = inventory.Id },
						databaseTransaction,
						cancellationToken: transactionCancellationToken));

					if (contents.Length > 0)
					{
						_ = await connection.ExecuteAsync(new CommandDefinition(
							InsertContentsSql,
						contents,
							databaseTransaction,
							cancellationToken: transactionCancellationToken));
					}
				}
			}, cancellationToken);
		}
		catch (PostgresException exception) when (
			exception.SqlState == PostgresErrorCodes.UniqueViolation
			&& exception.ConstraintName == "pk_inventory_contents")
		{
			throw new InventorySlotOccupiedException();
		}
		catch (PostgresException exception) when (
			exception.SqlState == PostgresErrorCodes.UniqueViolation
			&& exception.ConstraintName == "ux_inventory_contents_item_id")
		{
			throw new InventoryItemAlreadyPlacedException();
		}
	}

	private sealed class InventoryContentRow
	{
		public Guid InventoryId { get; set; }

		public int Slot { get; set; }

		public Guid ItemId { get; set; }

		public int Quantity { get; set; }
	}

	private sealed class RootInventoryOwnerRow
	{
		public Guid InventoryId { get; set; }

		public short OwnerType { get; set; }
	}

	private sealed class InventoryRevisionRow
	{
		public short OwnerType { get; set; }

		public long Revision { get; set; }
	}

	private readonly record struct InventoryToSave(Inventory Inventory, bool SaveContents);
}
