using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Mask.Modules.Catalog;

/// <summary>Тип категорії каталогу маска.</summary>
public sealed record ClothingMaskCatalogType : ClothingCatalogType
{
	private const int TypeCode = InventoryCodeValues.Items.Clothing.Mask;
	private const int ComponentIndexValue = 1;
	private const bool IsPropValue = false;

	private ClothingMaskCatalogType()
		: base(
			TypeCode,
			new InventoryItemType(TypeCode),
			IsPropValue,
			new ClothingCatalogComponentIndex(ComponentIndexValue))
	{
	}

	/// <summary>Єдиний екземпляр типу категорії.</summary>
	public static ClothingMaskCatalogType Instance { get; } = new();
}
