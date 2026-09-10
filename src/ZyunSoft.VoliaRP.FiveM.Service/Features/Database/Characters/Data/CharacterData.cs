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
	internal static CharacterData CreateDraft(DateTimeOffset now)
	{
		CharacterAppearanceSettings settings = new(
			new CharacterAppearanceEyeColorSetting((short)0),
			new CharacterAppearanceHeadBlendSetting(
				new CharacterAppearanceHeadBlendHeritage((short)0),
				new CharacterAppearanceHeadBlendHeritage((short)0),
				new CharacterAppearanceHeadBlendHeritage((short)0),
				new CharacterAppearanceHeadBlendHeritage((short)0),
				new CharacterAppearanceHeadBlendHeritage((short)0),
				new CharacterAppearanceHeadBlendHeritage((short)0),
				CharacterAppearanceFactor.Zero,
				CharacterAppearanceFactor.Zero,
				CharacterAppearanceFactor.Zero),
			new CharacterAppearanceFaceFeaturesSetting(
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero,
				CharacterAppearanceFaceFeatureValue.Zero),
			new CharacterAppearanceSkinSettings(
				new CharacterAppearanceSkinAgeingSetting(
					CharacterAppearanceSkinAgeingStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSkinBlemishSetting(
					CharacterAppearanceSkinBlemishStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSkinBodyBlemishSetting(
					CharacterAppearanceSkinBodyBlemishStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSkinComplexionSetting(
					CharacterAppearanceSkinComplexionStyle.Default,
					new CharacterAppearanceFactor(0)),
				new CharacterAppearanceSkinSunDamageSetting(
					CharacterAppearanceSkinSunDamageStyle.Default,
					new CharacterAppearanceFactor(0))),
			new CharacterAppearanceSkinMoleSetting(
				CharacterAppearanceSkinMoleStyle.Default,
				new CharacterAppearanceFactor(0)),
				new CharacterAppearanceChestHairSetting(
					CharacterAppearanceChestHairStyle.Default,
				new CharacterAppearanceHairColor(0),
				new CharacterAppearanceFactor(0)));

		return new CharacterData(
			CharacterIdentity.CreateDefault(),
			CharacterStatus.Creating,
			settings,
			now,
			now);
	}
}
