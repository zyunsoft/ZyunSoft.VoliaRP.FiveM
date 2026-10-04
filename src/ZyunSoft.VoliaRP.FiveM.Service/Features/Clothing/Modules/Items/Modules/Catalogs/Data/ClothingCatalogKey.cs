using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;

/// <summary>Унікальний ключ запису каталогу одягу.</summary>
public readonly record struct ClothingCatalogKey
{
	/// <summary>Створює ключ за категорією, GTA-колекцією та кодом запису.</summary>
	public ClothingCatalogKey(
		ClothingCatalogType type,
		ClothingCatalogCollectionCode collectionCode,
		string code)
	{
		ArgumentNullException.ThrowIfNull(type);
		if (collectionCode.Value is null
			|| string.IsNullOrWhiteSpace(code) || code.Trim().Length > 128)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Type = type;
		CollectionCode = collectionCode;
		Code = code.Trim();
	}

	/// <summary>Категорія окремого каталогу.</summary>
	public ClothingCatalogType Type { get; }
	/// <summary>Код GTA-колекції.</summary>
	public ClothingCatalogCollectionCode CollectionCode { get; }
	/// <summary>Код запису в межах колекції.</summary>
	public string Code { get; }
}
