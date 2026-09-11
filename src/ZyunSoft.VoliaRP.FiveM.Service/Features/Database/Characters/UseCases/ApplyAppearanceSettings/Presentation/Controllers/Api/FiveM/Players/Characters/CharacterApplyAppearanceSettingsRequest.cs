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

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Повний набір налаштувань зовнішності персонажа з API.
/// </summary>
public sealed class CharacterApplyAppearanceSettingsRequest
{
	public short EyeColor { get; init; }

	public required CharacterApplyAppearanceHeadBlend HeadBlend { get; init; }

	public required CharacterApplyAppearanceFaceFeatures FaceFeatures { get; init; }

	public required CharacterApplyAppearanceSkin Skin { get; init; }

	public required CharacterApplyAppearanceMole Mole { get; init; }

	public required CharacterApplyAppearanceChestHair ChestHair { get; init; }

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
			Mole.ToDomain(),
			ChestHair.ToDomain());
	}
}

/// <summary>
/// Параметри змішування походження та обличчя.
/// </summary>
public sealed class CharacterApplyAppearanceHeadBlend
{
	public short ShapeFirst { get; init; }

	public short ShapeSecond { get; init; }

	public short ShapeThird { get; init; }

	public short SkinFirst { get; init; }

	public short SkinSecond { get; init; }

	public short SkinThird { get; init; }

	public double ShapeMix { get; init; }

	public double SkinMix { get; init; }

	public double ThirdMix { get; init; }

	internal CharacterAppearanceSettingHeadBlend ToDomain()
	{
		return new CharacterAppearanceSettingHeadBlend(
			new CharacterAppearanceSettingHeadBlendHeritage(ShapeFirst),
			new CharacterAppearanceSettingHeadBlendHeritage(ShapeSecond),
			new CharacterAppearanceSettingHeadBlendHeritage(ShapeThird),
			new CharacterAppearanceSettingHeadBlendHeritage(SkinFirst),
			new CharacterAppearanceSettingHeadBlendHeritage(SkinSecond),
			new CharacterAppearanceSettingHeadBlendHeritage(SkinThird),
			new CharacterAppearanceFactor(ShapeMix),
			new CharacterAppearanceFactor(SkinMix),
			new CharacterAppearanceFactor(ThirdMix));
	}
}

/// <summary>
/// Параметри двадцяти morph-полів обличчя.
/// </summary>
public sealed class CharacterApplyAppearanceFaceFeatures
{
	public double NoseWidth { get; init; }

	public double NosePeakHeight { get; init; }

	public double NosePeakLength { get; init; }

	public double NoseBoneHeight { get; init; }

	public double NosePeakLowering { get; init; }

	public double NoseBoneTwist { get; init; }

	public double EyebrowHeight { get; init; }

	public double EyebrowDepth { get; init; }

	public double CheekboneHeight { get; init; }

	public double CheekboneWidth { get; init; }

	public double CheeksWidth { get; init; }

	public double Eyes { get; init; }

	public double Lips { get; init; }

	public double JawWidth { get; init; }

	public double JawHeight { get; init; }

	public double ChinLength { get; init; }

	public double ChinPosition { get; init; }

	public double ChinWidth { get; init; }

	public double ChinShape { get; init; }

	public double NeckThickness { get; init; }

	internal CharacterAppearanceSettingFaceFeatures ToDomain()
	{
		return new CharacterAppearanceSettingFaceFeatures(
			new CharacterAppearanceSettingFaceFeatureValue(NoseWidth),
			new CharacterAppearanceSettingFaceFeatureValue(NosePeakHeight),
			new CharacterAppearanceSettingFaceFeatureValue(NosePeakLength),
			new CharacterAppearanceSettingFaceFeatureValue(NoseBoneHeight),
			new CharacterAppearanceSettingFaceFeatureValue(NosePeakLowering),
			new CharacterAppearanceSettingFaceFeatureValue(NoseBoneTwist),
			new CharacterAppearanceSettingFaceFeatureValue(EyebrowHeight),
			new CharacterAppearanceSettingFaceFeatureValue(EyebrowDepth),
			new CharacterAppearanceSettingFaceFeatureValue(CheekboneHeight),
			new CharacterAppearanceSettingFaceFeatureValue(CheekboneWidth),
			new CharacterAppearanceSettingFaceFeatureValue(CheeksWidth),
			new CharacterAppearanceSettingFaceFeatureValue(Eyes),
			new CharacterAppearanceSettingFaceFeatureValue(Lips),
			new CharacterAppearanceSettingFaceFeatureValue(JawWidth),
			new CharacterAppearanceSettingFaceFeatureValue(JawHeight),
			new CharacterAppearanceSettingFaceFeatureValue(ChinLength),
			new CharacterAppearanceSettingFaceFeatureValue(ChinPosition),
			new CharacterAppearanceSettingFaceFeatureValue(ChinWidth),
			new CharacterAppearanceSettingFaceFeatureValue(ChinShape),
			new CharacterAppearanceSettingFaceFeatureValue(NeckThickness));
	}
}

/// <summary>
/// Налаштування шкіри персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceSkin
{
	public required CharacterApplyAppearanceSkinLayer Ageing { get; init; }

	public required CharacterApplyAppearanceSkinLayer Blemish { get; init; }

	public required CharacterApplyAppearanceSkinLayer BodyBlemish { get; init; }

	public required CharacterApplyAppearanceSkinLayer Complexion { get; init; }

	public required CharacterApplyAppearanceSkinLayer SunDamage { get; init; }

	internal CharacterAppearanceSettingSkin ToDomain()
	{
		ArgumentNullException.ThrowIfNull(Ageing);
		ArgumentNullException.ThrowIfNull(Blemish);
		ArgumentNullException.ThrowIfNull(BodyBlemish);
		ArgumentNullException.ThrowIfNull(Complexion);
		ArgumentNullException.ThrowIfNull(SunDamage);

		return new CharacterAppearanceSettingSkin(
			new CharacterAppearanceSettingSkinAgeing(
				new CharacterAppearanceSettingSkinAgeingStyle(Ageing.Style),
				new CharacterAppearanceFactor(Ageing.Opacity)),
			new CharacterAppearanceSettingSkinBlemish(
				new CharacterAppearanceSettingSkinBlemishStyle(Blemish.Style),
				new CharacterAppearanceFactor(Blemish.Opacity)),
			new CharacterAppearanceSettingSkinBodyBlemish(
				new CharacterAppearanceSettingSkinBodyBlemishStyle(BodyBlemish.Style),
				new CharacterAppearanceFactor(BodyBlemish.Opacity)),
			new CharacterAppearanceSettingSkinComplexion(
				new CharacterAppearanceSettingSkinComplexionStyle(Complexion.Style),
				new CharacterAppearanceFactor(Complexion.Opacity)),
			new CharacterAppearanceSettingSkinSunDamage(
				new CharacterAppearanceSettingSkinSunDamageStyle(SunDamage.Style),
				new CharacterAppearanceFactor(SunDamage.Opacity)));
	}
}

/// <summary>
/// Стиль і прозорість одного параметра шкіри.
/// </summary>
public sealed class CharacterApplyAppearanceSkinLayer
{
	public int Style { get; init; }

	public double Opacity { get; init; }
}

/// <summary>
/// Налаштування родимок персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceMole
{
	public int Style { get; init; }

	public double Opacity { get; init; }

	internal CharacterAppearanceSettingSkinMole ToDomain()
	{
		return new CharacterAppearanceSettingSkinMole(
			new CharacterAppearanceSettingSkinMoleStyle(Style),
			new CharacterAppearanceFactor(Opacity));
	}
}

/// <summary>
/// Налаштування волосся на грудях персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceChestHair
{
	public int Style { get; init; }

	public short Color { get; init; }

	public double Opacity { get; init; }

	internal CharacterAppearanceSettingChestHair ToDomain()
	{
		return new CharacterAppearanceSettingChestHair(
			new CharacterAppearanceSettingChestHairStyle(Style),
			new CharacterAppearanceHairColor(Color),
			new CharacterAppearanceFactor(Opacity));
	}
}
