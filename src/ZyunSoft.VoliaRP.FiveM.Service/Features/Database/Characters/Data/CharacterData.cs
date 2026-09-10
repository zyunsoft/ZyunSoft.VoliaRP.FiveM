using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;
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
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.Identity;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Змінні typed-дані персонажа.
/// </summary>
public sealed record CharacterData(
	CharacterIdentity Identity,
	CharacterStatus Status,
	CharacterAppearanceSettings AppearanceSettings,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt)
{
	internal static CharacterData CreateDraft(
		DateTimeOffset now,
		CharacterGender gender = CharacterGender.Male)
	{
		CharacterAppearanceSettings settings = new(
			new CharacterAppearanceSettingEyeColor((short)0),
			new CharacterAppearanceSettingHeadBlend(
				new CharacterAppearanceSettingHeadBlendHeritage((short)0),
				new CharacterAppearanceSettingHeadBlendHeritage((short)0),
				new CharacterAppearanceSettingHeadBlendHeritage((short)0),
				new CharacterAppearanceSettingHeadBlendHeritage((short)0),
				new CharacterAppearanceSettingHeadBlendHeritage((short)0),
				new CharacterAppearanceSettingHeadBlendHeritage((short)0),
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

		return new CharacterData(
			CharacterIdentity.CreateDefault(gender),
			CharacterStatus.Creating,
			settings,
			now,
			now);
	}
}
