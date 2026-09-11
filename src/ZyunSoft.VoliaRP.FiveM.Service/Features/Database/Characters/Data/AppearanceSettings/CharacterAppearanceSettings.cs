using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Heritage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Mole;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Style;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;

/// <summary>
/// Налаштування зовнішності персонажа, що зберігаються в його typed-даних.
/// </summary>
public sealed record CharacterAppearanceSettings(
	CharacterAppearanceSettingEyeColor EyeColor,
	CharacterAppearanceSettingHeadBlend HeadBlend,
	CharacterAppearanceSettingFaceFeatures FaceFeatures,
	CharacterAppearanceSettingSkin Skin,
	CharacterAppearanceSettingSkinMole Mole,
	CharacterAppearanceSettingChestHair ChestHair)
{
	internal static CharacterAppearanceSettings CreateDefault(CharacterGender gender)
	{
		CharacterAppearanceSettingHeadBlendHeritageCode heritageCode = gender switch
		{
			CharacterGender.Male => CharacterAppearanceSettingHeadBlendHeritageCode.Benjamin,
			CharacterGender.Female => CharacterAppearanceSettingHeadBlendHeritageCode.Hannah,
			_ => throw new ArgumentOutOfRangeException(nameof(gender), gender, "Невідома стать персонажа.")
		};
		CharacterAppearanceSettingHeadBlendHeritage heritage = new(heritageCode);

		return new CharacterAppearanceSettings(
			new CharacterAppearanceSettingEyeColor((short)0),
			new CharacterAppearanceSettingHeadBlend(
				heritage,
				heritage,
				heritage,
				heritage,
				heritage,
				heritage,
				CharacterAppearanceFactor.Zero,
				CharacterAppearanceFactor.Zero,
				CharacterAppearanceFactor.Zero),
			new CharacterAppearanceSettingFaceFeatures(
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero,
				CharacterAppearanceSettingFaceFeatureValue.Zero),
			new CharacterAppearanceSettingSkin(
				new CharacterAppearanceSettingSkinAgeing(
					CharacterAppearanceSettingSkinAgeingStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSettingSkinBlemish(
					CharacterAppearanceSettingSkinBlemishStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSettingSkinBodyBlemish(
					CharacterAppearanceSettingSkinBodyBlemishStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSettingSkinComplexion(
					CharacterAppearanceSettingSkinComplexionStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSettingSkinSunDamage(
					CharacterAppearanceSettingSkinSunDamageStyle.Default,
					new CharacterAppearanceFactor(0))),
			new CharacterAppearanceSettingSkinMole(
				CharacterAppearanceSettingSkinMoleStyle.Default,
				new CharacterAppearanceFactor(0)),
			new CharacterAppearanceSettingChestHair(
				CharacterAppearanceSettingChestHairStyle.Default,
				new CharacterAppearanceHairColor(0),
				new CharacterAppearanceFactor(0)));
	}
}
