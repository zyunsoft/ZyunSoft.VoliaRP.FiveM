using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Mole;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;

/// <summary>
/// Налаштування зовнішності персонажа, що зберігаються в його typed-даних.
/// </summary>
public sealed record CharacterAppearanceSettings(
	CharacterAppearanceEyeColorSetting EyeColor,
	CharacterAppearanceHeadBlendSetting HeadBlend,
	CharacterAppearanceFaceFeaturesSetting FaceFeatures,
	CharacterAppearanceSkinSettings Skin,
	CharacterAppearanceSkinMoleSetting Mole,
	CharacterAppearanceChestHairSetting ChestHair);
