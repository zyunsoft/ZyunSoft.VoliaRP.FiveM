using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Bracelet.Modules.Catalog;

/// <summary>Тип категорії каталогу браслет.</summary>
public sealed record ClothingBraceletCatalogType : ClothingCatalogType
{
	private const int TypeCode = InventoryCodeValues.Items.Clothing.Bracelet;
	private const int ComponentIndexValue = 7;
	private const bool IsPropValue = true;

	private ClothingBraceletCatalogType()
		: base(
			TypeCode,
			new InventoryItemType(TypeCode),
			IsPropValue,
			new ClothingCatalogComponentIndex(ComponentIndexValue))
	{
	}

	/// <summary>Єдиний екземпляр типу категорії.</summary>
	public static ClothingBraceletCatalogType Instance { get; } = new();
}
