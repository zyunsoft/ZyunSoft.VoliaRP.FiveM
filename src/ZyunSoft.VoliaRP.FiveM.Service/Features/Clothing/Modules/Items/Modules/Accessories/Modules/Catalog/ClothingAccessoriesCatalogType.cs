using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Accessories.Modules.Catalog;

/// <summary>Тип категорії каталогу аксесуари.</summary>
public sealed record ClothingAccessoriesCatalogType : ClothingCatalogType
{
	private const int TypeCode = InventoryCodeValues.Items.Clothing.Accessories;
	private const int ComponentIndexValue = 7;
	private const bool IsPropValue = false;

	private ClothingAccessoriesCatalogType()
		: base(
			TypeCode,
			new InventoryItemType(TypeCode),
			IsPropValue,
			new ClothingCatalogComponentIndex(ComponentIndexValue))
	{
	}

	/// <summary>Єдиний екземпляр типу категорії.</summary>
	public static ClothingAccessoriesCatalogType Instance { get; } = new();
}
