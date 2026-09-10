using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;

/// <summary>
/// Агреговані налаштування шкіри персонажа.
/// </summary>
public sealed record CharacterAppearanceSkinSettings(
	CharacterAppearanceSkinAgeingSetting Ageing,
	CharacterAppearanceSkinBlemishSetting Blemish,
	CharacterAppearanceSkinBodyBlemishSetting BodyBlemish,
	CharacterAppearanceSkinComplexionSetting Complexion,
	CharacterAppearanceSkinSunDamageSetting SunDamage);
