using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Headwear.Modules.Catalog;

/// <summary>Тип категорії каталогу головний убір.</summary>
public sealed record ClothingHeadwearCatalogType : ClothingCatalogType
{
	private const int TypeCode = InventoryCodeValues.Items.Clothing.Headwear;
	private const int ComponentIndexValue = 0;
	private const bool IsPropValue = true;

	private ClothingHeadwearCatalogType()
		: base(
			TypeCode,
			new InventoryItemType(TypeCode),
			IsPropValue,
			new ClothingCatalogComponentIndex(ComponentIndexValue))
	{
	}

	/// <summary>Єдиний екземпляр типу категорії.</summary>
	public static ClothingHeadwearCatalogType Instance { get; } = new();
}
