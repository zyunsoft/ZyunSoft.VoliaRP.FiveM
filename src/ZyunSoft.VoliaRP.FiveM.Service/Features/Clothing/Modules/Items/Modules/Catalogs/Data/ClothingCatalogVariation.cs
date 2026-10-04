using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;

/// <summary>
/// Збережений варіант предмета, наприклад застібнутий або розстібнутий стан.
/// </summary>
public sealed record ClothingCatalogVariation
{
	/// <summary>
	/// Створює варіант предмета одягу.
	/// </summary>
	public ClothingCatalogVariation(
		string code,
		string name,
		ClothingCatalogComponentIndex drawable,
		ClothingCatalogComponentIndex texture,
		ClothingCatalogComponentIndex palette)
	{
		if (string.IsNullOrWhiteSpace(code)
			|| code.Trim().Length > 64
			|| string.IsNullOrWhiteSpace(name)
			|| name.Trim().Length > 128)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Code = code.Trim();
		Name = name.Trim();
		Drawable = drawable;
		Texture = texture;
		Palette = palette;
	}

	/// <summary>
	/// Стабільний код варіанта в межах предмета каталогу.
	/// </summary>
	public string Code { get; }

	/// <summary>
	/// Назва варіанта.
	/// </summary>
	public string Name { get; }

	/// <summary>
	/// Індекс моделі або drawable.
	/// </summary>
	public ClothingCatalogComponentIndex Drawable { get; }

	/// <summary>
	/// Індекс текстури.
	/// </summary>
	public ClothingCatalogComponentIndex Texture { get; }

	/// <summary>
	/// Палітра компонента GTA.
	/// </summary>
	public ClothingCatalogComponentIndex Palette { get; }
}
