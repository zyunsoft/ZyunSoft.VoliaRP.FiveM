using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;

/// <summary>
/// Параметри змішування батьківських облич, задані модифікатором одягу.
/// </summary>
public sealed record ClothingCatalogHeadBlend
{
	/// <summary>
	/// Створює параметри змішування облич.
	/// </summary>
	[JsonConstructor]
	public ClothingCatalogHeadBlend(
		ClothingCatalogHeritage shapeFirst,
		ClothingCatalogHeritage shapeSecond,
		ClothingCatalogHeritage shapeThird,
		ClothingCatalogHeritage skinFirst,
		ClothingCatalogHeritage skinSecond,
		ClothingCatalogHeritage skinThird,
		ClothingCatalogFactor shapeMix,
		ClothingCatalogFactor skinMix,
		ClothingCatalogFactor thirdMix)
	{
		ShapeFirst = shapeFirst;
		ShapeSecond = shapeSecond;
		ShapeThird = shapeThird;
		SkinFirst = skinFirst;
		SkinSecond = skinSecond;
		SkinThird = skinThird;
		ShapeMix = shapeMix;
		SkinMix = skinMix;
		ThirdMix = thirdMix;
	}

	/// <summary>Перша модель обличчя для форми.</summary>
	public ClothingCatalogHeritage ShapeFirst { get; }
	/// <summary>Друга модель обличчя для форми.</summary>
	public ClothingCatalogHeritage ShapeSecond { get; }
	/// <summary>Третя модель обличчя для форми.</summary>
	public ClothingCatalogHeritage ShapeThird { get; }
	/// <summary>Перша модель обличчя для тону шкіри.</summary>
	public ClothingCatalogHeritage SkinFirst { get; }
	/// <summary>Друга модель обличчя для тону шкіри.</summary>
	public ClothingCatalogHeritage SkinSecond { get; }
	/// <summary>Третя модель обличчя для тону шкіри.</summary>
	public ClothingCatalogHeritage SkinThird { get; }
	/// <summary>Баланс змішування форм обличчя.</summary>
	public ClothingCatalogFactor ShapeMix { get; }
	/// <summary>Баланс змішування тону шкіри.</summary>
	public ClothingCatalogFactor SkinMix { get; }
	/// <summary>Вплив третьої моделі обличчя.</summary>
	public ClothingCatalogFactor ThirdMix { get; }
}
