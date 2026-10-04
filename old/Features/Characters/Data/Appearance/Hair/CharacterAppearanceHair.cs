using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;

/// <summary>
/// GTA-параметри зачіски персонажа.
/// </summary>
public sealed record CharacterAppearanceHair
{
	/// <summary>
	/// Створює параметри зачіски.
	/// </summary>
	public CharacterAppearanceHair(
		CharacterAppearanceCollectionCode collectionCode,
		CharacterAppearanceIndex drawable,
		CharacterAppearanceIndex texture,
		CharacterAppearanceColor primaryColor,
		CharacterAppearanceColor highlightColor)
	{
		if (collectionCode.Value is null)
		{
			throw new CharacterAppearanceValueInvalidException();
		}

		CollectionCode = collectionCode;
		Drawable = drawable;
		Texture = texture;
		PrimaryColor = primaryColor;
		HighlightColor = highlightColor;
	}

	/// <summary>
	/// Код колекції волосся GTA.
	/// </summary>
	public CharacterAppearanceCollectionCode CollectionCode { get; }

	/// <summary>
	/// Індекс моделі зачіски.
	/// </summary>
	public CharacterAppearanceIndex Drawable { get; }

	/// <summary>
	/// Індекс текстури зачіски.
	/// </summary>
	public CharacterAppearanceIndex Texture { get; }

	/// <summary>
	/// Основний колір волосся.
	/// </summary>
	public CharacterAppearanceColor PrimaryColor { get; }

	/// <summary>
	/// Колір відблисків волосся.
	/// </summary>
	public CharacterAppearanceColor HighlightColor { get; }
}
