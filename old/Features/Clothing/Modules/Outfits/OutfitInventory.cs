using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Accessories.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Backpack.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.BodyArmor.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Bracelet.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Decals.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Ears.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Footwear.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Headwear.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Legs.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Mask.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Torso.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Undershirt.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.UpperBody.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Watch.Modules.Catalog;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

using InventoryBase = ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

/// <summary>
/// Інвентар одного комплекту одягу з типізованими слотами.
/// </summary>
/// <remarks>
/// Створює інвентар, власником якого є предмет комплекту одягу.
/// </remarks>
/// <param name="outfitItemId">Ідентифікатор предмета комплекту.</param>
public sealed class OutfitInventory(InventoryItemId outfitItemId) : InventoryBase(InventoryAddress.ForItem(outfitItemId, inventoryType), slotDefinitions, maximumItemCount: slotDefinitions.Length)
{
	private static readonly InventorySlot maskSlot = new(1);
	private static readonly InventorySlot upperBodySlot = new(2);
	private static readonly InventorySlot legsSlot = new(3);
	private static readonly InventorySlot backpackSlot = new(4);
	private static readonly InventorySlot footwearSlot = new(5);
	private static readonly InventorySlot accessoriesSlot = new(6);
	private static readonly InventorySlot undershirtSlot = new(7);
	private static readonly InventorySlot bodyArmorSlot = new(8);
	private static readonly InventorySlot decalsSlot = new(9);
	private static readonly InventorySlot headwearSlot = new(10);
	private static readonly InventorySlot glassesSlot = new(11);
	private static readonly InventorySlot earsSlot = new(12);
	private static readonly InventorySlot watchSlot = new(13);
	private static readonly InventorySlot braceletSlot = new(14);
	private static readonly InventorySlot torsoSlot = new(15);
	private static readonly InventorySlotDefinition[] slotDefinitions =
	[
		new(maskSlot, ClothingMaskCatalogType.Instance.ItemType),
		new(upperBodySlot, ClothingUpperBodyCatalogType.Instance.ItemType),
		new(legsSlot, ClothingLegsCatalogType.Instance.ItemType),
		new(backpackSlot, ClothingBackpackCatalogType.Instance.ItemType),
		new(footwearSlot, ClothingFootwearCatalogType.Instance.ItemType),
		new(accessoriesSlot, ClothingAccessoriesCatalogType.Instance.ItemType),
		new(undershirtSlot, ClothingUndershirtCatalogType.Instance.ItemType),
		new(bodyArmorSlot, ClothingBodyArmorCatalogType.Instance.ItemType),
		new(decalsSlot, ClothingDecalsCatalogType.Instance.ItemType),
		new(headwearSlot, ClothingHeadwearCatalogType.Instance.ItemType),
		new(glassesSlot, ClothingGlassesCatalogType.Instance.ItemType),
		new(earsSlot, ClothingEarsCatalogType.Instance.ItemType),
		new(watchSlot, ClothingWatchCatalogType.Instance.ItemType),
		new(braceletSlot, ClothingBraceletCatalogType.Instance.ItemType),
		new(torsoSlot, ClothingTorsoCatalogType.Instance.ItemType)
	];
	private static readonly InventoryType inventoryType = new(OutfitInventoryTypeCodes.Garments);

	/// <summary>Повертає слот маски.</summary>
	public InventorySlot GetMaskSlot()
	{
		return maskSlot;
	}

	/// <summary>Повертає слот верхнього одягу.</summary>
	public InventorySlot GetUpperBodySlot()
	{
		return upperBodySlot;
	}

	/// <summary>Повертає слот штанів.</summary>
	public InventorySlot GetLegsSlot()
	{
		return legsSlot;
	}

	/// <summary>Повертає слот рюкзака.</summary>
	public InventorySlot GetBackpackSlot()
	{
		return backpackSlot;
	}

	/// <summary>Повертає слот взуття.</summary>
	public InventorySlot GetFootwearSlot()
	{
		return footwearSlot;
	}

	/// <summary>Повертає слот аксесуарів.</summary>
	public InventorySlot GetAccessoriesSlot()
	{
		return accessoriesSlot;
	}

	/// <summary>Повертає слот натільного одягу.</summary>
	public InventorySlot GetUndershirtSlot()
	{
		return undershirtSlot;
	}

	/// <summary>Повертає слот бронежилета.</summary>
	public InventorySlot GetBodyArmorSlot()
	{
		return bodyArmorSlot;
	}

	/// <summary>Повертає слот накладних деталей одягу.</summary>
	public InventorySlot GetDecalsSlot()
	{
		return decalsSlot;
	}

	/// <summary>Повертає слот головного убору.</summary>
	public InventorySlot GetHeadwearSlot()
	{
		return headwearSlot;
	}

	/// <summary>Повертає слот окулярів.</summary>
	public InventorySlot GetGlassesSlot()
	{
		return glassesSlot;
	}

	/// <summary>Повертає слот предметів для вух.</summary>
	public InventorySlot GetEarsSlot()
	{
		return earsSlot;
	}

	/// <summary>Повертає слот годинника.</summary>
	public InventorySlot GetWatchSlot()
	{
		return watchSlot;
	}

	/// <summary>Повертає слот браслета.</summary>
	public InventorySlot GetBraceletSlot()
	{
		return braceletSlot;
	}

	/// <summary>Повертає слот торса.</summary>
	public InventorySlot GetTorsoSlot()
	{
		return torsoSlot;
	}

	/// <summary>
	/// Повертає слот, який відповідає конкретному каталогу одягу.
	/// </summary>
	/// <param name="catalogType">Каталог типу предмета одягу.</param>
	/// <returns>Слот цього типу одягу.</returns>
	/// <exception cref="ArgumentNullException">Каталог не задано.</exception>
	/// <exception cref="OutfitClothingItemTypeInvalidException">Каталог не має слота в комплекті.</exception>
	public InventorySlot GetSlotFor(ClothingCatalogType catalogType)
	{
		ArgumentNullException.ThrowIfNull(catalogType);
		return catalogType switch
		{
			ClothingMaskCatalogType => GetMaskSlot(),
			ClothingUpperBodyCatalogType => GetUpperBodySlot(),
			ClothingLegsCatalogType => GetLegsSlot(),
			ClothingBackpackCatalogType => GetBackpackSlot(),
			ClothingFootwearCatalogType => GetFootwearSlot(),
			ClothingAccessoriesCatalogType => GetAccessoriesSlot(),
			ClothingUndershirtCatalogType => GetUndershirtSlot(),
			ClothingBodyArmorCatalogType => GetBodyArmorSlot(),
			ClothingDecalsCatalogType => GetDecalsSlot(),
			ClothingHeadwearCatalogType => GetHeadwearSlot(),
			ClothingGlassesCatalogType => GetGlassesSlot(),
			ClothingEarsCatalogType => GetEarsSlot(),
			ClothingWatchCatalogType => GetWatchSlot(),
			ClothingBraceletCatalogType => GetBraceletSlot(),
			ClothingTorsoCatalogType => GetTorsoSlot(),
			_ => throw new OutfitClothingItemTypeInvalidException()
		};
	}
}
