using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Modules.Catalog;

/// <summary>Тип категорії каталогу окуляри.</summary>
public sealed record ClothingGlassesCatalogType : ClothingCatalogType
{
	private const int TypeCode = InventoryCodeValues.Items.Clothing.Glasses;
	private const int ComponentIndexValue = 1;
	private const bool IsPropValue = true;

	private ClothingGlassesCatalogType()
		: base(
			TypeCode,
			new InventoryItemType(TypeCode),
			IsPropValue,
			new ClothingCatalogComponentIndex(ComponentIndexValue))
	{
	}

	/// <summary>Єдиний екземпляр типу категорії.</summary>
	public static ClothingGlassesCatalogType Instance { get; } = new();
}
