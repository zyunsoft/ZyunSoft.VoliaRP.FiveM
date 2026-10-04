using ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;

/// <summary>
/// Параметри курсорного читання окремого каталогу одягу.
/// </summary>
public sealed record ClothingCatalogQuery
{
	/// <summary>Створює запит до категорії каталогу.</summary>
	public ClothingCatalogQuery(
		ClothingCatalogType type,
		PageRequest page,
		ClothingCatalogCollectionCode? collectionCode = null)
	{
		ArgumentNullException.ThrowIfNull(page);
		ArgumentNullException.ThrowIfNull(type);

		Type = type;
		Page = page;
		CollectionCode = collectionCode;
	}

	/// <summary>Категорія одягу, каталог якої читається.</summary>
	public ClothingCatalogType Type { get; }
	/// <summary>Межі сторінки результатів.</summary>
	public PageRequest Page { get; }
	/// <summary>Необов’язковий фільтр GTA-колекції.</summary>
	public ClothingCatalogCollectionCode? CollectionCode { get; }
}
