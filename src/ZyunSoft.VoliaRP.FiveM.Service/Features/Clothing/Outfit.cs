using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;

/// <summary>
/// Аутфіт є предметом-контейнером із типізованими слотами для одягу.
/// </summary>
public sealed class Outfit : Inventory
{
	/// <summary>Створює новий порожній аутфіт.</summary>
	public Outfit()
		: this(OutfitName.Default)
	{
	}

	/// <summary>Створює новий порожній аутфіт із заданою назвою.</summary>
	public Outfit(OutfitName name)
		: base(InventoryOwnerTypeCodes.Item)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
	}

	/// <summary>Відновлює аутфіт зі збереженого стану.</summary>
	internal Outfit(Guid id, OutfitName name, long revision = 0)
		: base(id, InventoryOwnerTypeCodes.Item, revision)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
	}

	/// <summary>Назва аутфіта.</summary>
	public OutfitName Name { get; private set; }

	/// <summary>Змінює назву аутфіта.</summary>
	public void Rename(OutfitName name)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
	}

	/// <summary>Предмет одягу у відповідному типізованому слоті.</summary>
	public ClothingItem? GetItem(ClothingType type)
	{
		return Items.TryGetValue((int)type, out InventoryItem? item)
			? item as ClothingItem
			: null;
	}

	/// <summary>Розміщує предмет у слоті, визначеному його типом.</summary>
	public InventoryOperationItemChange PlaceItem(ClothingItem item)
	{
		ArgumentNullException.ThrowIfNull(item);
		return PlaceItem((int)item.Type, item);
	}

	/// <summary>Усі предмети аутфіта у порядку типізованих слотів.</summary>
	public IReadOnlyList<ClothingItem> GetItems()
	{
		return [.. Items.OrderBy(static entry => entry.Key).Select(static entry => (ClothingItem)entry.Value)];
	}

	/// <inheritdoc />
	protected override int? MaximumSlotCount => (int)ClothingType.Bracelet;

	/// <inheritdoc />
	protected override bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		return Enum.IsDefined((ClothingType)slot)
			&& item is ClothingItem clothingItem
			&& (int)clothingItem.Type == slot;
	}
}
