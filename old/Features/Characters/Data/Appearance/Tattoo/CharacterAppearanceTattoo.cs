using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Tattoo;

/// <summary>
/// GTA-параметри татуювання персонажа.
/// </summary>
public sealed record CharacterAppearanceTattoo
{
	/// <summary>
	/// Створює параметри татуювання.
	/// </summary>
	public CharacterAppearanceTattoo(
		CharacterAppearanceCollectionCode collectionCode,
		CharacterAppearanceTattooZone zone,
		CharacterAppearanceIndex overlay,
		CharacterAppearanceColor color,
		CharacterAppearanceFactor opacity)
	{
		if (collectionCode.Value is null || !Enum.IsDefined(zone))
		{
			throw new CharacterAppearanceValueInvalidException();
		}

		CollectionCode = collectionCode;
		Zone = zone;
		Overlay = overlay;
		Color = color;
		Opacity = opacity;
	}

	/// <summary>
	/// Код колекції татуювань GTA.
	/// </summary>
	public CharacterAppearanceCollectionCode CollectionCode { get; }

	/// <summary>
	/// Зона нанесення.
	/// </summary>
	public CharacterAppearanceTattooZone Zone { get; }

	/// <summary>
	/// Індекс татуювання в колекції.
	/// </summary>
	public CharacterAppearanceIndex Overlay { get; }

	/// <summary>
	/// Колір татуювання.
	/// </summary>
	public CharacterAppearanceColor Color { get; }

	/// <summary>
	/// Непрозорість татуювання.
	/// </summary>
	public CharacterAppearanceFactor Opacity { get; }
}
