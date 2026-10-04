using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;

/// <summary>
/// Запис окремого каталогу одягу для конкретної категорії та GTA-колекції.
/// </summary>
public sealed record ClothingCatalogOption
{
	/// <summary>
	/// Створює варіант одягу.
	/// </summary>
	public ClothingCatalogOption(
		ClothingCatalogType type,
		string code,
		string name,
		ClothingCatalogCollectionCode collectionCode,
		ClothingCatalogOptionDefinition definition,
		bool isEnabled = true)
	{
		ArgumentNullException.ThrowIfNull(type);
		ArgumentNullException.ThrowIfNull(definition);
		if (string.IsNullOrWhiteSpace(code)
			|| code.Trim().Length > 128
			|| string.IsNullOrWhiteSpace(name)
			|| name.Trim().Length > 128
			|| collectionCode.Value is null)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Type = type;
		Code = code.Trim();
		Name = name.Trim();
		CollectionCode = collectionCode;
		Definition = definition;
		IsEnabled = isEnabled;
	}

	/// <summary>Категорія окремого каталогу.</summary>
	public ClothingCatalogType Type { get; }
	/// <summary>Стабільний код предмета в межах категорії та GTA-колекції.</summary>
	public string Code { get; }
	/// <summary>Назва для інтерфейсів і журналів.</summary>
	public string Name { get; }
	/// <summary>Код GTA-колекції компонента.</summary>
	public ClothingCatalogCollectionCode CollectionCode { get; }
	/// <summary>Індекси GTA, варіації та ефекти предмета.</summary>
	public ClothingCatalogOptionDefinition Definition { get; }
	/// <summary>Ознака доступності предмета для нових операцій.</summary>
	public bool IsEnabled { get; }

}
