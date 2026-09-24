using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.ChestHair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Eye;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.FaceFeatures;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Mole;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ApplyAppearanceSettings.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Повний набір налаштувань зовнішності персонажа з API.
/// </summary>
public sealed record CharacterApplyAppearanceSettingsRequest(
	short EyeColor,
	CharacterAppearanceSettingHeadBlendModel HeadBlend,
	CharacterAppearanceSettingFaceFeaturesModel FaceFeatures,
	CharacterAppearanceSettingSkinModel Skin,
	CharacterAppearanceSettingSkinLayerModel Mole,
	CharacterAppearanceSettingChestHairModel ChestHair)
{
	internal CharacterAppearanceSettings ToDomain()
	{
		ArgumentNullException.ThrowIfNull(HeadBlend);
		ArgumentNullException.ThrowIfNull(FaceFeatures);
		ArgumentNullException.ThrowIfNull(Skin);
		ArgumentNullException.ThrowIfNull(Mole);
		ArgumentNullException.ThrowIfNull(ChestHair);

		return new CharacterAppearanceSettings(
			new CharacterAppearanceSettingEyeColor(EyeColor),
			HeadBlend.ToDomain(),
			FaceFeatures.ToDomain(),
			Skin.ToDomain(),
			new CharacterAppearanceSettingSkinMole(
				new CharacterAppearanceSettingSkinMoleStyle(Mole.Style),
				new CharacterAppearanceFactor(Mole.Opacity)),
			ChestHair.ToDomain());
	}
}
