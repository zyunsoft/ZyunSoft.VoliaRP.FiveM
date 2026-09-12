using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;

/// <summary>
/// Налаштування зовнішності персонажа для зовнішнього клієнта.
/// </summary>
public sealed record CharacterAppearanceSettingsModel(
	int EyeColor,
	CharacterAppearanceSettingHeadBlendModel HeadBlend,
	CharacterAppearanceSettingFaceFeaturesModel FaceFeatures,
	CharacterAppearanceSettingSkinModel Skin,
	CharacterAppearanceSettingSkinLayerModel Mole,
	CharacterAppearanceSettingChestHairModel ChestHair)
{
	public static CharacterAppearanceSettingsModel FromDomain(
		CharacterAppearanceSettings settings)
	{
		return new CharacterAppearanceSettingsModel(
			Convert.ToInt32(settings.EyeColor.Value, CultureInfo.InvariantCulture),
			CharacterAppearanceSettingHeadBlendModel.FromDomain(settings.HeadBlend),
			CharacterAppearanceSettingFaceFeaturesModel.FromDomain(settings.FaceFeatures),
			CharacterAppearanceSettingSkinModel.FromDomain(settings.Skin),
			CharacterAppearanceSettingSkinLayerModel.FromDomain(
				settings.Mole.Style.Value,
				settings.Mole.Opacity.Value),
			CharacterAppearanceSettingChestHairModel.FromDomain(settings.ChestHair));
	}
}
