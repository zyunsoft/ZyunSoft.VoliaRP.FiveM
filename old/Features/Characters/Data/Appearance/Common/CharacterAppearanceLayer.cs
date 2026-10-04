using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;

/// <summary>
/// GTA-параметри бороди, брів, макіяжу, рум’ян або помади.
/// </summary>
public sealed record CharacterAppearanceLayer
{
	/// <summary>
	/// Створює параметри елемента накладного шару.
	/// </summary>
	public CharacterAppearanceLayer(
		CharacterAppearanceCollectionCode collectionCode,
		CharacterAppearanceIndex style,
		CharacterAppearanceColor color,
		CharacterAppearanceFactor opacity)
	{
		if (collectionCode.Value is null)
		{
			throw new CharacterAppearanceValueInvalidException();
		}

		CollectionCode = collectionCode;
		Style = style;
		Color = color;
		Opacity = opacity;
	}

	/// <summary>
	/// Код колекції GTA.
	/// </summary>
	public CharacterAppearanceCollectionCode CollectionCode { get; }

	/// <summary>
	/// Індекс стилю.
	/// </summary>
	public CharacterAppearanceIndex Style { get; }

	/// <summary>
	/// Індекс кольору.
	/// </summary>
	public CharacterAppearanceColor Color { get; }

	/// <summary>
	/// Непрозорість шару.

	/// </summary>
	public CharacterAppearanceFactor Opacity { get; }
}
