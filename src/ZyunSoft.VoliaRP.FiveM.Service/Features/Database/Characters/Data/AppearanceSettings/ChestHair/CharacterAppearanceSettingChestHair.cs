using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;

/// <summary>
/// Базовий параметр волосся на грудях персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingChestHair(
	CharacterAppearanceSettingChestHairStyle Style,
	CharacterAppearanceHairColor Color,
	CharacterAppearanceFactor Opacity);
