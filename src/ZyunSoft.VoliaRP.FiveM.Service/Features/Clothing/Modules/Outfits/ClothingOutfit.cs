using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

/// <summary>
/// Аутфіт є предметом-контейнером із типізованими слотами для одягу.
/// </summary>
public sealed class ClothingOutfit : Inventory
{
	/// <summary>Явний перелік слотів комплекту; інше спорядження має власні слоти персонажа.</summary>
	public static IReadOnlyList<ClothingType> SlotTypes { get; } = Array.AsReadOnly<ClothingType>(
	[
		ClothingType.Mask,
		ClothingType.UpperBody,
		ClothingType.Trousers,
		ClothingType.Footwear,
		ClothingType.NeckAccessory,
		ClothingType.Undershirt,
		ClothingType.BodyArmor,
		ClothingType.Decal,
		ClothingType.Top,
		ClothingType.Hat,
		ClothingType.Glasses,
		ClothingType.Earrings,
		ClothingType.Watch,
		ClothingType.Bracelet
	]);

	/// <summary>Створює новий порожній аутфіт.</summary>
	public ClothingOutfit()
		: this(ClothingOutfitName.Default)
	{
	}

	/// <summary>Створює новий порожній аутфіт із заданою назвою.</summary>
	public ClothingOutfit(ClothingOutfitName name)
		: base(InventoryOwnerTypeCodes.Item)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
	}

	/// <summary>Відновлює аутфіт зі збереженого стану.</summary>
	internal ClothingOutfit(Guid id, ClothingOutfitName name, long revision = 0)
		: base(id, InventoryOwnerTypeCodes.Item, revision)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
	}

	/// <summary>Назва аутфіта.</summary>
	public ClothingOutfitName Name { get; private set; }

	/// <summary>Стать комплекту задають його речі; універсальні речі не обмежують сумісність.</summary>
	public ClothingGender Gender
	{
		get
		{
			ClothingGender? gender = null;
			foreach (Clothing item in GetItems())
			{
				if (item.Gender == ClothingGender.Unisex)
				{
					continue;
				}

				if (gender is not null && gender != item.Gender)
				{
					throw new ClothingOutfitGenderConflictException();
				}

				gender = item.Gender;
			}

			return gender ?? ClothingGender.Unisex;
		}
	}

	/// <summary>Змінює назву аутфіта.</summary>
	public void Rename(ClothingOutfitName name)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
	}

	/// <summary>Предмет одягу у відповідному типізованому слоті.</summary>
	public Clothing? GetItem(ClothingType type)
	{
		return Items.TryGetValue((int)type, out InventoryItem? item)
			? item as Clothing
			: null;
	}

	/// <summary>Розміщує предмет у слоті, визначеному його типом.</summary>
	public InventoryOperationItemChange PlaceItem(Clothing item)
	{
		ArgumentNullException.ThrowIfNull(item);
		return PlaceItem((int)item.Type, item);
	}

	/// <summary>Усі предмети аутфіта у порядку типізованих слотів.</summary>
	public IReadOnlyList<Clothing> GetItems()
	{
		return [.. Items.OrderBy(static entry => entry.Key).Select(static entry => (Clothing)entry.Value)];
	}

	/// <inheritdoc />
	protected override int? MaximumSlotCount => (int)ClothingType.Bracelet;

	/// <inheritdoc />
	protected override bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		if (!SlotTypes.Contains((ClothingType)slot)
			|| item is not Clothing clothingItem
			|| (int)clothingItem.Type != slot)
		{
			return false;
		}

		ClothingGender outfitGender = Gender;
		return clothingItem.Gender == ClothingGender.Unisex
			|| outfitGender == ClothingGender.Unisex
			|| clothingItem.Gender == outfitGender;
	}
}
