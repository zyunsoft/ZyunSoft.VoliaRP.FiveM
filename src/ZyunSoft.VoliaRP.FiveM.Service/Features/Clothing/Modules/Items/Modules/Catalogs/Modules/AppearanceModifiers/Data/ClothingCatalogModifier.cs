using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;

/// <summary>
/// Типізована зміна базової зовнішності, яку може надавати предмет одягу.
/// </summary>
[JsonPolymorphic(TypeDiscriminatorPropertyName = "kind")]
[JsonDerivedType(typeof(ClothingCatalogHairModifier), "hair")]
[JsonDerivedType(typeof(ClothingCatalogFaceFeatureModifier), "face-feature")]
[JsonDerivedType(typeof(ClothingCatalogHeadBlendModifier), "head-blend")]
public abstract record ClothingCatalogModifier;

/// <summary>
/// Заміна зачіски, яку застосовують разом із предметом одягу.
/// </summary>
public sealed record ClothingCatalogHairModifier : ClothingCatalogModifier
{
	/// <summary>
	/// Створює зміну зачіски.
	/// </summary>
	public ClothingCatalogHairModifier(
		ClothingCatalogCollectionCode collectionCode,
		ClothingCatalogComponentIndex drawable,
		ClothingCatalogComponentIndex texture)
	{
		if (collectionCode.Value is null)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		CollectionCode = collectionCode;
		Drawable = drawable;
		Texture = texture;
	}

	/// <summary>
	/// GTA-колекція зачіски.
	/// </summary>
	public ClothingCatalogCollectionCode CollectionCode { get; }

	/// <summary>
	/// Індекс зачіски.
	/// </summary>
	public ClothingCatalogComponentIndex Drawable { get; }

	/// <summary>
	/// Індекс текстури зачіски.
	/// </summary>
	public ClothingCatalogComponentIndex Texture { get; }
}

/// <summary>
/// Заміна однієї риси обличчя, яку застосовують разом із предметом одягу.
/// </summary>
public sealed record ClothingCatalogFaceFeatureModifier : ClothingCatalogModifier
{
	/// <summary>
	/// Створює зміну риси обличчя.
	/// </summary>
	public ClothingCatalogFaceFeatureModifier(
		int featureIndex,
		ClothingCatalogFaceFeatureValue value)
	{
		if (featureIndex is < 0 or > 19)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		FeatureIndex = featureIndex;
		Value = value;
	}

	/// <summary>
	/// Індекс риси обличчя GTA від 0 до 19.
	/// </summary>
	public int FeatureIndex { get; }

	/// <summary>
	/// Значення риси в діапазоні від -1 до 1.
	/// </summary>
	public ClothingCatalogFaceFeatureValue Value { get; }
}

/// <summary>
/// Заміна змішування обличчя, яку застосовують разом із предметом одягу.
/// </summary>
public sealed record ClothingCatalogHeadBlendModifier : ClothingCatalogModifier
{
	/// <summary>
	/// Створює заміну параметрів змішування обличчя.
	/// </summary>
	public ClothingCatalogHeadBlendModifier(ClothingCatalogHeadBlend value)
	{
		ArgumentNullException.ThrowIfNull(value);
		Value = value;
	}

	/// <summary>
	/// Параметри змішування обличчя.
	/// </summary>
	public ClothingCatalogHeadBlend Value { get; }
}
