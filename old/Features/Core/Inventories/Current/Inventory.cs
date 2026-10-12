using System.Collections.ObjectModel;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Базова реалізація інвентаря. Конкретна фіча задає слоти й місткість та може перевизначити правила.
/// </summary>
public abstract class Inventory
{
	private readonly Dictionary<InventorySlot, InventorySlotDefinition> slotsByNumber;
	private readonly List<InventoryItemPlacement> items = [];

	internal bool HasLoadedItems { get; private set; }

	/// <summary>
	/// Створює інвентар із власною адресою, слотами та обмеженнями місткості.
	/// </summary>
	/// <param name="address">Адреса екземпляра інвентаря.</param>
	/// <param name="slots">Слоти інвентаря.</param>
	/// <param name="maximumItemCount">Максимальна кількість предметів; <see langword="null"/> означає відсутність обмеження.</param>
	/// <param name="maximumWeight">Максимальна вага; <see langword="null"/> означає відсутність обмеження.</param>
	protected Inventory(
		InventoryAddress address,
		IEnumerable<InventorySlotDefinition>? slots = null,
		int? maximumItemCount = null,
		InventoryWeight? maximumWeight = null)
	{
		if (address.OwnerType.Value <= 0)
		{
			throw new InventoryOwnerTypeInvalidException();
		}

		if (!address.OwnerKey.IsValid)
		{
			throw new InventoryEntityKeyInvalidException();
		}

		if (address.InventoryType.Value <= 0)
		{
			throw new InventoryTypeInvalidException();
		}

		InventorySlotDefinition[] slotDefinitions = slots?.ToArray() ?? [];
		if (slotDefinitions.Any(static slot => slot is null))
		{
			throw new InventorySlotDefinitionRequiredException();
		}

		slotsByNumber = [];
		foreach (InventorySlotDefinition slot in slotDefinitions)
		{
			if (!slotsByNumber.TryAdd(slot.Slot, slot))
			{
				throw new InventorySlotAlreadyDefinedException();
			}
		}

		if (maximumItemCount is <= 0)
		{
			throw new InventoryMaximumItemCountInvalidException();
		}

		if (slotDefinitions.Length > 0 && maximumItemCount is > 0 && maximumItemCount > slotDefinitions.Length)
		{
			throw new InventoryMaximumItemCountExceedsSlotCountException();
		}

		Address = address;
		Slots = new ReadOnlyCollection<InventorySlotDefinition>(slotDefinitions);
		MaximumItemCount = maximumItemCount ?? (slotDefinitions.Length > 0 ? slotDefinitions.Length : null);
		MaximumWeight = maximumWeight;
	}

	/// <summary>Адреса цього інвентаря.</summary>
	public InventoryAddress Address { get; }

	/// <summary>Слоти, які задає конкретний тип інвентаря.</summary>
	public IReadOnlyCollection<InventorySlotDefinition> Slots { get; }

	/// <summary>Максимальна кількість предметів у цьому інвентарі.</summary>
	public int? MaximumItemCount { get; }

	/// <summary>Максимальна вага предметів у цьому інвентарі.</summary>
	public InventoryWeight? MaximumWeight { get; }

	/// <summary>Предмети, які зараз містить цей інвентар.</summary>
	public IReadOnlyList<InventoryItemPlacement> Items { get; private set; } = [];

	/// <summary>Поточна вага предметів цього інвентаря.</summary>
	public virtual InventoryWeight CurrentWeight
	{
		get
		{
			InventoryWeight weight = InventoryWeight.Zero;
			foreach (InventoryItemPlacement item in items)
			{
				weight += item.Weight;
			}

			return weight;
		}
	}

	/// <summary>Перевіряє, чи приймає інвентар предмет у вказаному слоті.</summary>
	public virtual bool CanPlace(InventoryItemType itemType, InventorySlot? slot)
	{
		if (Slots.Count == 0)
		{
			return slot is null;
		}

		return slot is { } value
			&& slotsByNumber.TryGetValue(value, out InventorySlotDefinition? definition)
			&& definition.Accepts(itemType);
	}

	/// <summary>Перевіряє правила фічі та кидає помилку, якщо предмет не можна розмістити.</summary>
	public virtual void EnsureCanPlace(InventoryItemType itemType, InventorySlot? slot)
	{
		if (itemType.Value <= 0)
		{
			throw new InventoryItemTypeInvalidException();
		}

		if (slot is { } value && value.Value <= 0)
		{
			throw new InventorySlotInvalidException();
		}

		if (!CanPlace(itemType, slot))
		{
			throw new InventoryItemNotAllowedInSlotException();
		}
	}

	/// <summary>Знаходить єдиний слот, який приймає тип предмета.</summary>
	public virtual InventorySlot GetSlotFor(InventoryItemType itemType)
	{
		if (itemType.Value <= 0)
		{
			throw new InventoryItemTypeInvalidException();
		}

		InventorySlotDefinition[] matchingSlots = [.. Slots
			.Where(slot => slot.Accepts(itemType))
			.Take(2)];

		return matchingSlots.Length switch
		{
			0 => throw new InventoryItemNotAllowedInSlotException(),
			1 => matchingSlots[0].Slot,
			_ => throw new InventoryItemSlotAmbiguousException()
		};
	}

	/// <summary>Повертає перший вільний слот із тих, що задає цей інвентар.</summary>
	public virtual InventorySlot GetFirstFreeSlot()
	{
		foreach (InventorySlotDefinition slot in Slots)
		{
			if (!items.Any(item => item.Slot == slot.Slot))
			{
				return slot.Slot;
			}
		}

		throw new InventoryFullException();
	}

	/// <summary>Перевіряє, чи містить інвентар предмет із таким ідентифікатором.</summary>
	public bool ContainsItem(InventoryItemId itemId)
	{
		return items.Any(item => item.ItemId == itemId);
	}

	/// <summary>Додає предмет до поточного стану агрегату після успішного збереження.</summary>
	public virtual void AddItem(InventoryItemPlacement item)
	{
		ArgumentNullException.ThrowIfNull(item);
		if (item.Inventory != Address)
		{
			throw new InventoryItemAddressMismatchException();
		}

		EnsureCanPlace(item.ItemType, item.Slot);
		if (items.Any(existing => existing.ItemId == item.ItemId))
		{
			throw new InventoryItemAlreadyInInventoryException();
		}

		if (item.Slot is { } slot && items.Any(existing => existing.Slot == slot))
		{
			throw new InventorySlotOccupiedException();
		}

		if (MaximumItemCount is { } maximumItemCount && items.Count >= maximumItemCount)
		{
			throw new InventoryFullException();
		}

		if (MaximumWeight is { } maximumWeight && (CurrentWeight + item.Weight).Grams > maximumWeight.Grams)
		{
			throw new InventoryWeightLimitExceededException();
		}

		items.Add(item);
		RefreshReadOnlyItems();
	}

	/// <summary>Заміщує предмети агрегату станом, прочитаним із постійного сховища.</summary>
	internal void LoadItems(IEnumerable<InventoryItemPlacement> loadedItems)
	{
		ArgumentNullException.ThrowIfNull(loadedItems);
		InventoryItemPlacement[] snapshot = [.. loadedItems];
		if (snapshot.Any(item => item.Inventory != Address))
		{
			throw new InventoryItemAddressMismatchException();
		}

		items.Clear();
		items.AddRange(snapshot);
		HasLoadedItems = true;
		RefreshReadOnlyItems();
	}

	/// <summary>Змінює слот предмета в уже завантаженому стані агрегату.</summary>
	internal void SwapItems(InventoryItemId firstItemId, InventoryItemId secondItemId)
	{
		var firstIndex = items.FindIndex(item => item.ItemId == firstItemId);
		var secondIndex = items.FindIndex(item => item.ItemId == secondItemId);
		if (firstIndex < 0 || secondIndex < 0)
		{
			throw new InventoryItemNotPlacedException();
		}

		InventoryItemPlacement first = items[firstIndex];
		InventoryItemPlacement second = items[secondIndex];
		items[firstIndex] = first with { Slot = second.Slot };
		items[secondIndex] = second with { Slot = first.Slot };
		RefreshReadOnlyItems();
	}

	/// <summary>Переміщує предмет з цього агрегату до цільового інвентаря після успішного збереження.</summary>
	internal void MoveItemTo(
		InventoryItemPlacement item,
		Inventory destination,
		InventorySlot? destinationSlot)
	{
		var sourceIndex = items.FindIndex(existing => existing.ItemId == item.ItemId);
		if (sourceIndex < 0)
		{
			throw new InventoryItemNotPlacedException();
		}

		if (ReferenceEquals(this, destination))
		{
			items[sourceIndex] = item with { Slot = destinationSlot };
			RefreshReadOnlyItems();
			return;
		}

		items.RemoveAt(sourceIndex);
		RefreshReadOnlyItems();
		destination.AddItem(item with { Inventory = destination.Address, Slot = destinationSlot });
	}

	private void RefreshReadOnlyItems()
	{
		Items = Array.AsReadOnly(items.ToArray());
	}
}
