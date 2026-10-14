namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

/// <summary>Створює типізовані моделі предметів і слотів для відповіді API.</summary>
public sealed class InventoryItemModelFactory
{
	private readonly Dictionary<Type, IInventoryItemModelMapper> mappersByItemType;

	internal InventoryItemModelFactory(IEnumerable<IInventoryItemModelMapper> mappers)
	{
		mappersByItemType = mappers.ToDictionary(static mapper => mapper.ItemType);
	}

	/// <summary>Перетворює предмет у його зареєстровану модель.</summary>
	public InventoryItemModel FromDomain(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		if (!mappersByItemType.TryGetValue(item.GetType(), out IInventoryItemModelMapper? mapper))
		{
			throw new ArgumentOutOfRangeException(
				nameof(item),
				item.GetType(),
				$"Для типу предмета {item.GetType().Name} не зареєстровано модель відповіді.");
		}

		InventoryItemModel model = mapper.Map(item, this);
		return model with
		{
			Id = item.Id,
			Quantity = item.Quantity,
			WeightGrams = item.Weight.Grams
		};
	}

	/// <summary>Створює модель слота з предметом або порожнім значенням.</summary>
	public InventorySlotModel<InventoryItemModel> MapSlot(int slot, InventoryItem? item)
	{
		return new InventorySlotModel<InventoryItemModel>
		{
			Slot = slot,
			Item = item is null ? null : FromDomain(item)
		};
	}

	/// <summary>Створює моделі вказаних слотів інвентаря.</summary>
	public IReadOnlyList<InventorySlotModel<InventoryItemModel>> MapSlots(
		Inventory inventory,
		IEnumerable<int> slots)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		ArgumentNullException.ThrowIfNull(slots);

		return [.. slots.Select(slot => MapSlot(slot, inventory.GetItem(slot)))];
	}
}
