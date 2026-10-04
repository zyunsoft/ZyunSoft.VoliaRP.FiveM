using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.ChestHair;

/// <summary>
/// Базовий параметр волосся на грудях персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingChestHair(
	CharacterAppearanceSettingChestHairStyle Style,
	CharacterAppearanceColor Color,
	CharacterAppearanceFactor Opacity);
