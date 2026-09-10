using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Style;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage;

/// <summary>
/// Стандартний параметр sun damage персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingSkinSunDamage(
	CharacterAppearanceSettingSkinSunDamageStyle Style,
	CharacterAppearanceFactor Opacity);
