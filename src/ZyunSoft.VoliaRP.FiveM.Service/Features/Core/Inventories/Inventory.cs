using System.Collections.ObjectModel;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Базовий агрегат інвентаря, який сам може бути предметом іншого інвентаря.
/// </summary>
public abstract class Inventory : InventoryItem
{
	private readonly Dictionary<int, InventoryItem> items = [];

	/// <summary>Створює інвентар із новим ідентифікатором.</summary>
	/// <param name="ownerType">Тип сутності, яка безпосередньо володіє інвентарем.</param>
	/// <param name="revision">Ревізія збереженого інвентаря або нуль для нового.</param>
	protected Inventory(short ownerType, long revision = 0)
		: this(Guid.NewGuid(), ownerType, revision)
	{
	}

	/// <summary>
	/// Відновлює інвентар із наявним ідентифікатором.
	/// </summary>
	/// <param name="id">GUID інвентаря.</param>
	/// <param name="ownerType">Тип сутності, яка безпосередньо володіє інвентарем.</param>
	/// <param name="revision">Ревізія збереженого інвентаря або нуль для нового.</param>
	protected Inventory(Guid id, short ownerType, long revision = 0)
		: base(id, maximumStackSize: 1)
	{
		if (ownerType <= 0)
		{
			throw new InventoryOwnerTypeInvalidException();
		}
		if (revision < 0)
		{
			throw new InventoryRevisionInvalidException();
		}

		OwnerType = ownerType;
		Revision = revision;
		Items = new ReadOnlyDictionary<int, InventoryItem>(items);
	}

	/// <summary>
	/// Числовий код типу безпосереднього власника. Значення визначає конкретна фіча,
	/// а ядро лише зберігає його разом з інвентарем.
	/// </summary>
	public short OwnerType { get; }

	/// <summary>Ревізія стану, відновлена або підтверджена базою даних.</summary>
	public long Revision { get; private set; }

	/// <summary>
	/// Найвищий інвентар у поточному ланцюжку вкладення.
	/// </summary>
	public Inventory RootInventory
	{
		get
		{
			Inventory root = this;
			while (root.ParentInventory is { } parentInventory)
			{
				root = parentInventory;
			}

			return root;
		}
	}

	/// <summary>
	/// Максимальна кількість слотів. Значення <see langword="null"/> означає, що кількість не обмежена.
	/// Нумерація слотів починається з одиниці.
	/// </summary>
	protected virtual int? MaximumSlotCount => null;

	/// <summary>
	/// Предмети інвентаря за номерами зайнятих слотів.
	/// </summary>
	public IReadOnlyDictionary<int, InventoryItem> Items { get; }

	/// <summary>
	/// Максимальна вага вмісту інвентаря. Значення <see langword="null"/> означає відсутність ліміту.
	/// </summary>
	public virtual InventoryWeight? MaximumWeight => null;

	/// <summary>
	/// Сумарна вага предметів у слотах.
	/// </summary>
	public virtual InventoryWeight ContentsWeight
	{
		get
		{
			InventoryWeight weight = InventoryWeight.Zero;
			foreach (InventoryItem item in items.Values)
			{
				weight += item.Weight;
			}

			return weight;
		}
	}

	/// <summary>
	/// Вага інвентаря як предмета.
	/// </summary>
	protected sealed override InventoryWeight CalculateWeight(int quantity)
	{
		if (quantity != 1)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		return CalculateWeight(ContentsWeight);
	}

	/// <summary>
	/// Розміщує предмет у вільний дозволений слот.
	/// </summary>
	/// <param name="slot">Номер слота.</param>
	/// <param name="item">Предмет для розміщення.</param>
	/// <returns>Запис створення або додавання предмета для історії.</returns>
	public InventoryOperationItemChange PlaceItem(int slot, InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);
		if (item.IsDestroyed)
		{
			throw new InventoryItemDestroyedException();
		}
		EnsureValidSlot(slot);

		if (!IsSlotAvailable(slot) || !IsItemAllowedInSlot(slot, item))
		{
			throw new InventorySlotUnavailableException();
		}

		if (items.ContainsKey(slot))
		{
			throw new InventorySlotOccupiedException();
		}

		EnsureCanContain(item);

		items.Add(slot, item);
		item.AttachTo(this);
		return new(
			item.Id,
			null,
			null,
			null,
			null,
			Id,
			slot,
			item.Quantity,
			item.Weight);
	}

	/// <summary>
	/// Переміщує предмет у вказаний слот іншого інвентаря та повертає зміну для історії.
	/// </summary>
	public InventoryOperationItemChange MoveItemTo(
		Inventory destinationInventory,
		int sourceSlot,
		int destinationSlot)
	{
		ArgumentNullException.ThrowIfNull(destinationInventory);
		EnsureValidSlot(sourceSlot);
		EnsureValidSlot(destinationSlot);

		if (ReferenceEquals(this, destinationInventory) && sourceSlot == destinationSlot)
		{
			throw new InventorySlotUnavailableException();
		}

		InventoryItem item = GetItem(sourceSlot)
			?? throw new InventoryItemNotPlacedException();
		EnsureCanRemoveItem(sourceSlot, item);
		var quantity = item.Quantity;
		InventoryWeight weight = item.Weight;

		_ = RemoveItem(sourceSlot);
		try
		{
			_ = destinationInventory.PlaceItem(destinationSlot, item);
		}
		catch
		{
			AttachItemWithoutChecks(sourceSlot, item);
			throw;
		}

		return new(
			item.Id,
			Id,
			sourceSlot,
			quantity,
			weight,
			destinationInventory.Id,
			destinationSlot,
			item.Quantity,
			item.Weight);
	}

	/// <summary>
	/// Міняє місцями два предмети та повертає обидві зміни для історії.
	/// Перевірки ваги виконуються для кінцевого стану обох інвентарів.
	/// </summary>
	public IReadOnlyList<InventoryOperationItemChange> SwapItemsWith(
		Inventory otherInventory,
		int slot,
		int otherSlot)
	{
		ArgumentNullException.ThrowIfNull(otherInventory);
		EnsureValidSlot(slot);
		EnsureValidSlot(otherSlot);

		if (ReferenceEquals(this, otherInventory) && slot == otherSlot)
		{
			throw new InventorySlotUnavailableException();
		}

		InventoryItem item = GetItem(slot) ?? throw new InventoryItemNotPlacedException();
		InventoryItem otherItem = otherInventory.GetItem(otherSlot)
			?? throw new InventoryItemNotPlacedException();

		EnsureCanReplaceItem(slot, item, otherItem);
		otherInventory.EnsureCanReplaceItem(otherSlot, otherItem, item);
		EnsureItemAllowedInSlot(slot, otherItem);
		otherInventory.EnsureItemAllowedInSlot(otherSlot, item);

		var itemQuantity = item.Quantity;
		InventoryWeight itemWeight = item.Weight;
		var otherItemQuantity = otherItem.Quantity;
		InventoryWeight otherItemWeight = otherItem.Weight;

		_ = RemoveItem(slot);
		_ = otherInventory.RemoveItem(otherSlot);
		var itemPlaced = false;
		var otherItemPlaced = false;
		try
		{
			AttachItemWithoutChecks(slot, otherItem);
			itemPlaced = true;
			otherInventory.AttachItemWithoutChecks(otherSlot, item);
			otherItemPlaced = true;

			if (item is Inventory itemInventory)
			{
				itemInventory.EnsureNoContainmentCycle();
			}
			if (otherItem is Inventory otherItemInventory)
			{
				otherItemInventory.EnsureNoContainmentCycle();
			}

			EnsureCurrentWeightWithinLimits();
			otherInventory.EnsureCurrentWeightWithinLimits();
		}
		catch
		{
			if (otherItemPlaced)
			{
				_ = otherInventory.RemoveItem(otherSlot);
			}
			if (itemPlaced)
			{
				_ = RemoveItem(slot);
			}

			AttachItemWithoutChecks(slot, item);
			otherInventory.AttachItemWithoutChecks(otherSlot, otherItem);
			throw;
		}

		InventoryOperationItemChange[] changes =
		[
			new(item.Id, Id, slot, itemQuantity, itemWeight,
				otherInventory.Id, otherSlot, item.Quantity, item.Weight),
			new(otherItem.Id, otherInventory.Id, otherSlot, otherItemQuantity, otherItemWeight,
				Id, slot, otherItem.Quantity, otherItem.Weight)
		];

		return Array.AsReadOnly(changes);
	}

	/// <summary>
	/// Замінює предмет у цьому інвентарі предметом з іншого інвентаря та знищує замінений предмет.
	/// </summary>
	public IReadOnlyList<InventoryOperationItemChange> ReplaceItemAndDestroy(
		Inventory sourceInventory,
		int destinationSlot,
		int sourceSlot)
	{
		ArgumentNullException.ThrowIfNull(sourceInventory);
		EnsureValidSlot(destinationSlot);
		EnsureValidSlot(sourceSlot);
		if (ReferenceEquals(this, sourceInventory))
		{
			throw new InventorySlotUnavailableException();
		}

		InventoryItem replacedItem = GetItem(destinationSlot)
			?? throw new InventoryItemNotPlacedException();
		InventoryItem replacementItem = sourceInventory.GetItem(sourceSlot)
			?? throw new InventoryItemNotPlacedException();
		EnsureCanReplaceItem(destinationSlot, replacedItem, replacementItem);
		sourceInventory.EnsureCanRemoveItem(sourceSlot, replacementItem);
		EnsureItemAllowedInSlot(destinationSlot, replacementItem);
		if (replacedItem is Inventory { Items.Count: > 0 })
		{
			throw new InventoryItemContainerNotEmptyException();
		}

		var replacedQuantity = replacedItem.Quantity;
		InventoryWeight replacedWeight = replacedItem.Weight;
		var replacementQuantity = replacementItem.Quantity;
		InventoryWeight replacementWeight = replacementItem.Weight;
		_ = RemoveItem(destinationSlot);
		_ = sourceInventory.RemoveItem(sourceSlot);
		var replacementPlaced = false;
		try
		{
			AttachItemWithoutChecks(destinationSlot, replacementItem);
			replacementPlaced = true;
			if (replacementItem is Inventory itemInventory)
			{
				itemInventory.EnsureNoContainmentCycle();
			}

			EnsureCurrentWeightWithinLimits();
			sourceInventory.EnsureCurrentWeightWithinLimits();
		}
		catch
		{
			if (replacementPlaced)
			{
				_ = RemoveItem(destinationSlot);
			}

			AttachItemWithoutChecks(destinationSlot, replacedItem);
			sourceInventory.AttachItemWithoutChecks(sourceSlot, replacementItem);
			throw;
		}

		replacedItem.MarkDestroyed();
		InventoryOperationItemChange[] changes =
		[
			new(
				replacedItem.Id,
				Id,
				destinationSlot,
				replacedQuantity,
				replacedWeight,
				null,
				null,
				null,
				null),
			new(
				replacementItem.Id,
				sourceInventory.Id,
				sourceSlot,
				replacementQuantity,
				replacementWeight,
				Id,
				destinationSlot,
				replacementItem.Quantity,
				replacementItem.Weight)
		];
		return Array.AsReadOnly(changes);
	}

	/// <summary>
	/// Повертає перший вільний слот, у який дозволено розмістити предмет.
	/// Пошук відбувається за зростанням номера слота.
	/// Інвентар з обмеженим набором допустимих слотів має задати
	/// <see cref="MaximumSlotCount"/> або перевизначити пошук.
	/// </summary>
	/// <param name="item">Предмет, для якого шукається слот.</param>
	/// <returns>Номер першого сумісного вільного слота.</returns>
	/// <exception cref="InventoryFullException">Немає вільного слота для цього предмета.</exception>
	public virtual int GetFirstFreeSlot(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		long maximumSlot = MaximumSlotCount ?? int.MaxValue;
		for (long slotNumber = 1; slotNumber <= maximumSlot; slotNumber++)
		{
			var slot = (int)slotNumber;

			if (!items.ContainsKey(slot) && IsItemAllowedInSlot(slot, item))
			{
				EnsureCanContain(item);
				return slot;
			}
		}

		throw new InventoryFullException();
	}

	/// <summary>
	/// Повертає предмет у слоті або <see langword="null"/>, якщо слот порожній.
	/// </summary>
	public InventoryItem? GetItem(int slot)
	{
		EnsureValidSlot(slot);
		return items.GetValueOrDefault(slot);
	}

	internal int GetSlotOf(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);
		foreach ((var slot, InventoryItem candidate) in items)
		{
			if (ReferenceEquals(candidate, item))
			{
				return slot;
			}
		}

		throw new InventoryItemNotPlacedException();
	}

	/// <summary>
	/// Повертає перший за номером слот із сумісним стеком, у якому ще є місце.
	/// </summary>
	/// <param name="item">Предмет, який потрібно додати до стека.</param>
	/// <returns>Слот і наявний предмет або <see langword="null"/>, якщо такого стека немає.</returns>
	public KeyValuePair<int, InventoryItem>? FindCompatibleStack(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		KeyValuePair<int, InventoryItem>? firstCompatibleStack = null;
		foreach (KeyValuePair<int, InventoryItem> entry in items)
		{
			InventoryItem candidate = entry.Value;
			if (candidate.Quantity < candidate.MaximumStackSize
				&& candidate.CanStackWith(item)
				&& (firstCompatibleStack is null || entry.Key < firstCompatibleStack.Value.Key))
			{
				firstCompatibleStack = entry;
			}
		}

		return firstCompatibleStack;
	}

	/// <summary>
	/// Переносить кількість зі стека в іншому інвентарі до сумісного стека цього інвентаря
	/// та повертає зміни для запису в історію.
	/// Якщо вихідний стек спорожнів, його предмет вилучається зі слота.
	/// </summary>
	/// <param name="sourceInventory">Інвентар, з якого забирається кількість.</param>
	/// <param name="sourceSlot">Слот вихідного стека.</param>
	/// <param name="destinationSlot">Слот стека-приймача в цьому інвентарі.</param>
	/// <param name="quantity">Кількість для перенесення.</param>
	/// <returns>Зміни вихідного стека та стека-приймача для історії операцій.</returns>
	public IReadOnlyList<InventoryOperationItemChange> MergeItemFrom(
		Inventory sourceInventory,
		int sourceSlot,
		int destinationSlot,
		int quantity)
	{
		ArgumentNullException.ThrowIfNull(sourceInventory);
		EnsureValidSlot(destinationSlot);

		InventoryItem sourceItem = sourceInventory.GetItem(sourceSlot)
			?? throw new InventoryItemNotPlacedException();
		InventoryItem destinationItem = GetItem(destinationSlot)
			?? throw new InventoryItemNotPlacedException();

		if (ReferenceEquals(sourceItem, destinationItem))
		{
			throw new InventoryItemStackIncompatibleException();
		}

		destinationItem.EnsureCanStackWith(sourceItem);

		if (quantity <= 0
			|| quantity > sourceItem.Quantity
			|| quantity > destinationItem.MaximumStackSize - destinationItem.Quantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		var originalSourceQuantity = sourceItem.Quantity;
		InventoryWeight originalSourceWeight = sourceItem.Weight;
		var originalDestinationQuantity = destinationItem.Quantity;
		InventoryWeight originalDestinationWeight = destinationItem.Weight;
		var sourceStackConsumed = quantity == originalSourceQuantity;
		if (sourceStackConsumed)
		{
			_ = sourceInventory.RemoveItem(sourceSlot);
		}
		else
		{
			_ = sourceItem.ChangeQuantity(originalSourceQuantity - quantity);
		}

		try
		{
			_ = destinationItem.ChangeQuantity(destinationItem.Quantity + quantity);
		}
		catch
		{
			_ = sourceStackConsumed ? sourceInventory.PlaceItem(sourceSlot, sourceItem) : sourceItem.ChangeQuantity(originalSourceQuantity);

			throw;
		}
		if (sourceStackConsumed)
		{
			sourceItem.MarkDestroyed();
		}

		InventoryOperationItemChange[] changes =
		[
			new(
				sourceItem.Id,
				sourceInventory.Id,
				sourceSlot,
				originalSourceQuantity,
				originalSourceWeight,
				sourceStackConsumed ? null : sourceInventory.Id,
				sourceStackConsumed ? null : sourceSlot,
				sourceStackConsumed ? null : sourceItem.Quantity,
				sourceStackConsumed ? null : sourceItem.Weight),
			new(
				destinationItem.Id,
				Id,
				destinationSlot,
				originalDestinationQuantity,
				originalDestinationWeight,
				Id,
				destinationSlot,
				destinationItem.Quantity,
				destinationItem.Weight)
		];

		return Array.AsReadOnly(changes);
	}

	/// <summary>
	/// Відокремлює частину стека в новий предмет, розміщує його в іншому слоті цього інвентаря
	/// та повертає зміни обох стеків для запису в історію. Тип предмета створює новий екземпляр
	/// і копіює власні дані.
	/// </summary>
	/// <param name="sourceSlot">Слот початкового стека.</param>
	/// <param name="destinationSlot">Вільний слот для нового стека.</param>
	/// <param name="quantity">Кількість предметів у новому стеку.</param>
	public IReadOnlyList<InventoryOperationItemChange> SplitStack(
		int sourceSlot,
		int destinationSlot,
		int quantity)
	{
		EnsureValidSlot(sourceSlot);
		EnsureValidSlot(destinationSlot);

		InventoryItem sourceItem = GetItem(sourceSlot)
			?? throw new InventoryItemNotPlacedException();
		if (sourceSlot == destinationSlot
			|| items.ContainsKey(destinationSlot)
			|| !IsSlotAvailable(destinationSlot))
		{
			throw new InventorySlotUnavailableException();
		}

		if (quantity <= 0 || quantity >= sourceItem.Quantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		InventoryItem splitItem = sourceItem.CreateSplit(quantity);
		if (!IsItemAllowedInSlot(destinationSlot, splitItem))
		{
			throw new InventorySlotUnavailableException();
		}

		var originalQuantity = sourceItem.Quantity;
		InventoryWeight originalWeight = sourceItem.Weight;
		_ = sourceItem.ChangeQuantity(originalQuantity - splitItem.Quantity);
		try
		{
			_ = PlaceItem(destinationSlot, splitItem);
		}
		catch
		{
			_ = sourceItem.ChangeQuantity(originalQuantity);
			throw;
		}

		InventoryOperationItemChange[] changes =
		[
			new(
				sourceItem.Id,
				Id,
				sourceSlot,
				originalQuantity,
				originalWeight,
				Id,
				sourceSlot,
				sourceItem.Quantity,
				sourceItem.Weight),
			new(
				splitItem.Id,
				null,
				null,
				null,
				null,
				Id,
				destinationSlot,
				splitItem.Quantity,
				splitItem.Weight)
		];

		return Array.AsReadOnly(changes);
	}

	/// <summary>
	/// Знищує предмет у слоті та повертає запис вилучення для історії.
	/// Контейнер можна знищити лише після спорожнення.
	/// </summary>
	/// <param name="slot">Слот предмета.</param>
	/// <returns>Запис вилучення предмета для історії.</returns>
	public InventoryOperationItemChange DestroyItem(int slot)
	{
		InventoryItem item = GetItem(slot) ?? throw new InventoryItemNotPlacedException();
		EnsureCanRemoveItem(slot, item);
		if (item is Inventory { Items.Count: > 0 })
		{
			throw new InventoryItemContainerNotEmptyException();
		}

		var quantity = item.Quantity;
		InventoryWeight weight = item.Weight;
		_ = RemoveItem(slot);
		item.MarkDestroyed();

		return new(item.Id, Id, slot, quantity, weight, null, null, null, null);
	}

	internal InventoryItem? RemoveItem(int slot)
	{
		EnsureValidSlot(slot);

		if (!items.Remove(slot, out InventoryItem? item))
		{
			return null;
		}

		item.DetachFrom(this);
		return item;
	}

	/// <summary>
	/// Перевіряє, чи дозволяє конкретна фіча розмістити цей тип предмета у слоті.
	/// </summary>
	protected virtual bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		return true;
	}

	/// <summary>
	/// Перевіряє, чи можна забрати предмет зі слота без порушення правил інвентаря.
	/// Підмодулі можуть заборонити вилучення предмета, який визначає місткість контейнера.
	/// </summary>
	protected virtual void EnsureCanRemoveItem(int slot, InventoryItem item)
	{
	}

	/// <summary>
	/// Перевіряє, чи дозволяє фіча поглинути предмет під час заміни іншим.
	/// За замовчуванням заміна підпорядковується тим самим правилам, що й вилучення.
	/// </summary>
	protected virtual void EnsureCanReplaceItem(int slot, InventoryItem item, InventoryItem replacement)
	{
		EnsureCanRemoveItem(slot, item);
	}

	/// <summary>
	/// Розраховує вагу вмісту після розміщення предмета.
	/// </summary>
	protected virtual InventoryWeight CalculateContentsWeightAfterPlacing(InventoryItem item)
	{
		return ContentsWeight + item.Weight;
	}

	/// <summary>
	/// Розраховує повну вагу інвентаря з переданою вагою вмісту.
	/// </summary>
	protected virtual InventoryWeight CalculateWeight(InventoryWeight contentsWeight)
	{
		return contentsWeight;
	}

	/// <summary>
	/// Розраховує вагу вмісту після зміни ваги вже розміщеного предмета.
	/// </summary>
	protected virtual InventoryWeight CalculateContentsWeightAfterChangingItemWeight(
		InventoryItem item,
		InventoryWeight newWeight)
	{
		return ContentsWeight - item.Weight + newWeight;
	}

	private void EnsureCanContain(InventoryItem item)
	{
		if (item.ParentInventory is not null)
		{
			throw new InventoryItemAlreadyPlacedException();
		}

		if (item is Inventory nestedInventory && WouldCreateContainmentCycle(nestedInventory))
		{
			throw new InventoryItemContainerCycleException();
		}

		InventoryWeight projectedContentsWeight = CalculateContentsWeightAfterPlacing(item);
		EnsureMaximumWeight(projectedContentsWeight);

		if (ParentInventory is { } parentInventory)
		{
			parentInventory.EnsureCanChangeItemWeight(this, CalculateWeight(projectedContentsWeight));
		}
	}

	private bool WouldCreateContainmentCycle(Inventory nestedInventory)
	{
		for (Inventory? current = this; current is not null; current = current.ParentInventory)
		{
			if (ReferenceEquals(current, nestedInventory))
			{
				return true;
			}
		}

		return false;
	}

	internal void EnsureCanChangeItemWeight(InventoryItem item, InventoryWeight newWeight)
	{
		InventoryWeight projectedContentsWeight = CalculateContentsWeightAfterChangingItemWeight(item, newWeight);
		EnsureMaximumWeight(projectedContentsWeight);

		if (ParentInventory is { } parentInventory)
		{
			parentInventory.EnsureCanChangeItemWeight(this, CalculateWeight(projectedContentsWeight));
		}
	}

	private void EnsureMaximumWeight(InventoryWeight contentsWeight)
	{
		if (MaximumWeight is { } maximumWeight && contentsWeight.Grams > maximumWeight.Grams)
		{
			throw new InventoryWeightLimitExceededException();
		}
	}

	private bool IsSlotAvailable(int slot)
	{
		return MaximumSlotCount is not { } maximumSlotCount || slot <= maximumSlotCount;
	}

	private void EnsureItemAllowedInSlot(int slot, InventoryItem item)
	{
		if (!IsSlotAvailable(slot) || !IsItemAllowedInSlot(slot, item))
		{
			throw new InventorySlotUnavailableException();
		}
	}

	private void AttachItemWithoutChecks(int slot, InventoryItem item)
	{
		items.Add(slot, item);
		item.AttachTo(this);
	}

	private static void EnsureValidSlot(int slot)
	{
		if (slot <= 0)
		{
			throw new InventorySlotInvalidException();
		}
	}

	internal void MarkPersisted(long revision)
	{
		if (revision <= 0 || revision < Revision)
		{
			throw new InventoryRevisionInvalidException();
		}

		Revision = revision;
	}

	internal bool AreContentsLoaded { get; private set; }

	internal void MarkContentsLoaded()
	{
		AreContentsLoaded = true;
	}

	private void EnsureCurrentWeightWithinLimits()
	{
		EnsureMaximumWeight(ContentsWeight);
		ParentInventory?.EnsureCurrentWeightWithinLimits();
	}

	private void EnsureNoContainmentCycle()
	{
		HashSet<Inventory> visited = new(ReferenceEqualityComparer.Instance);
		for (Inventory? current = this; current is not null; current = current.ParentInventory)
		{
			if (!visited.Add(current))
			{
				throw new InventoryItemContainerCycleException();
			}
		}
	}
}
