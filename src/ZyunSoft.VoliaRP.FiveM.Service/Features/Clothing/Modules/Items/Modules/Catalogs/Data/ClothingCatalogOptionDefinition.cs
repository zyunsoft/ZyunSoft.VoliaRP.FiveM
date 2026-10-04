using System.Collections.ObjectModel;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;

/// <summary>
/// GTA-дані предмета одягу, його варіацій та додаткових змін зовнішності.
/// </summary>
public sealed record ClothingCatalogOptionDefinition
{
	/// <summary>
	/// Створює визначення предмета одягу або аксесуара.
	/// </summary>
	public ClothingCatalogOptionDefinition(
		ClothingCatalogComponentIndex drawable,
		ClothingCatalogComponentIndex texture,
		ClothingCatalogComponentIndex palette,
		InventoryWeight weight,
		IEnumerable<ClothingCatalogVariation>? variations = null,
		IEnumerable<ClothingCatalogModifier>? modifiers = null)
	{
		ClothingCatalogVariation[] variationArray = variations?.ToArray() ?? [];
		ClothingCatalogModifier[] modifierArray = modifiers?.ToArray() ?? [];
		if (variationArray.Any(static variation => variation is null)
			|| variationArray.Select(static variation => variation.Code)
				.Distinct(StringComparer.Ordinal).Count() != variationArray.Length
			|| modifierArray.Any(static modifier => modifier is null))
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Drawable = drawable;
		Texture = texture;
		Palette = palette;
		Variations = new ReadOnlyCollection<ClothingCatalogVariation>(variationArray);
		Modifiers = new ReadOnlyCollection<ClothingCatalogModifier>(modifierArray);
		Weight = weight;
	}

	/// <summary>
	/// Індекс базової моделі.
	/// </summary>
	public ClothingCatalogComponentIndex Drawable { get; }

	/// <summary>
	/// Індекс базової текстури.

	/// </summary>
	public ClothingCatalogComponentIndex Texture { get; }

	/// <summary>
	/// Палітра базового компонента.
	/// </summary>
	public ClothingCatalogComponentIndex Palette { get; }

	/// <summary>
	/// Зареєстровані стани речі, наприклад різні положення одягу.
	/// </summary>
	public IReadOnlyList<ClothingCatalogVariation> Variations { get; }

	/// <summary>
	/// Додаткові зміни зовнішності, що діють разом із предметом.
	/// </summary>
	public IReadOnlyList<ClothingCatalogModifier> Modifiers { get; }

	/// <summary>
	/// Власна вага одного екземпляра предмета одягу.
	/// </summary>
	public InventoryWeight Weight { get; }

	/// <summary>
	/// Повертає зареєстровану варіацію за її кодом.
	/// </summary>
	public ClothingCatalogVariation? FindVariation(string? code)
	{
		return code is null
			? null
			: Variations.FirstOrDefault(variation => string.Equals(
				variation.Code,
				code,
				StringComparison.Ordinal));
	}
}
