using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>Повний набір параметрів зовнішності для API та збереження.</summary>
public record CharacterAppearanceModel
{
	public int AppearanceHeadShapeFirstId { get; init; }
	public int AppearanceHeadShapeSecondId { get; init; }
	public int AppearanceHeadShapeThirdId { get; init; }
	public int AppearanceHeadSkinFirstId { get; init; }
	public int AppearanceHeadSkinSecondId { get; init; }
	public int AppearanceHeadSkinThirdId { get; init; }
	public double AppearanceHeadShapeMix { get; init; }
	public double AppearanceHeadSkinMix { get; init; }
	public double AppearanceHeadThirdMix { get; init; }
	public double AppearanceNoseWidth { get; init; }
	public double AppearanceNosePeakHeight { get; init; }
	public double AppearanceNosePeakLength { get; init; }
	public double AppearanceNoseBoneHeight { get; init; }
	public double AppearanceNosePeakLowering { get; init; }
	public double AppearanceNoseBoneTwist { get; init; }
	public double AppearanceEyebrowHeight { get; init; }
	public double AppearanceEyebrowDepth { get; init; }
	public double AppearanceCheekboneHeight { get; init; }
	public double AppearanceCheekboneWidth { get; init; }
	public double AppearanceCheeksWidth { get; init; }
	public double AppearanceEyes { get; init; }
	public double AppearanceLips { get; init; }
	public double AppearanceJawWidth { get; init; }
	public double AppearanceJawHeight { get; init; }
	public double AppearanceChinLength { get; init; }
	public double AppearanceChinPosition { get; init; }
	public double AppearanceChinWidth { get; init; }
	public double AppearanceChinShape { get; init; }
	public double AppearanceNeckThickness { get; init; }
	public short AppearanceEyeColorCode { get; init; }
	public string AppearanceHairCode { get; init; } = string.Empty;
	public short AppearanceHairPrimaryColorCode { get; init; }
	public short AppearanceHairHighlightColorCode { get; init; }
	public string? AppearanceBeardCode { get; init; }
	public short? AppearanceBeardColorCode { get; init; }
	public short? AppearanceBeardSecondaryColorCode { get; init; }
	public double? AppearanceBeardOpacity { get; init; }
	public string? AppearanceEyebrowsCode { get; init; }
	public short? AppearanceEyebrowsColorCode { get; init; }
	public short? AppearanceEyebrowsSecondaryColorCode { get; init; }
	public double? AppearanceEyebrowsOpacity { get; init; }
	public string? AppearanceMakeupCode { get; init; }
	public short? AppearanceMakeupColorCode { get; init; }
	public short? AppearanceMakeupSecondaryColorCode { get; init; }
	public double? AppearanceMakeupOpacity { get; init; }
	public string? AppearanceBlushCode { get; init; }
	public short? AppearanceBlushColorCode { get; init; }
	public short? AppearanceBlushSecondaryColorCode { get; init; }
	public double? AppearanceBlushOpacity { get; init; }
	public string? AppearanceLipstickCode { get; init; }
	public short? AppearanceLipstickColorCode { get; init; }
	public short? AppearanceLipstickSecondaryColorCode { get; init; }
	public double? AppearanceLipstickOpacity { get; init; }
	public string? AppearanceSkinAgeingCode { get; init; }
	public double? AppearanceSkinAgeingOpacity { get; init; }
	public string? AppearanceSkinBlemishCode { get; init; }
	public double? AppearanceSkinBlemishOpacity { get; init; }
	public string? AppearanceSkinBodyBlemishCode { get; init; }
	public double? AppearanceSkinBodyBlemishOpacity { get; init; }
	public string? AppearanceSkinAddBodyBlemishesCode { get; init; }
	public double? AppearanceSkinAddBodyBlemishesOpacity { get; init; }
	public string? AppearanceSkinComplexionCode { get; init; }
	public double? AppearanceSkinComplexionOpacity { get; init; }
	public string? AppearanceSkinSunDamageCode { get; init; }
	public double? AppearanceSkinSunDamageOpacity { get; init; }
	public string? AppearanceSkinMoleCode { get; init; }
	public double? AppearanceSkinMoleOpacity { get; init; }
	public string? AppearanceChestHairCode { get; init; }
	public short? AppearanceChestHairColorCode { get; init; }
	public short? AppearanceChestHairSecondaryColorCode { get; init; }
	public double? AppearanceChestHairOpacity { get; init; }
	public string[] AppearanceTattooCodes { get; init; } = [];

	internal CharacterAppearances ToAppearances()
	{
		return CharacterAppearances.Create(
			new CharacterAppearanceHeritage(AppearanceHeadShapeFirstId),
			new CharacterAppearanceHeritage(AppearanceHeadShapeSecondId),
			new CharacterAppearanceHeritage(AppearanceHeadShapeThirdId),
			new CharacterAppearanceHeritage(AppearanceHeadSkinFirstId),
			new CharacterAppearanceHeritage(AppearanceHeadSkinSecondId),
			new CharacterAppearanceHeritage(AppearanceHeadSkinThirdId),
			new CharacterAppearanceMix(AppearanceHeadShapeMix),
			new CharacterAppearanceMix(AppearanceHeadSkinMix),
			new CharacterAppearanceMix(AppearanceHeadThirdMix),
			new CharacterAppearanceFaceFeatureValue(AppearanceNoseWidth),
			new CharacterAppearanceFaceFeatureValue(AppearanceNosePeakHeight),
			new CharacterAppearanceFaceFeatureValue(AppearanceNosePeakLength),
			new CharacterAppearanceFaceFeatureValue(AppearanceNoseBoneHeight),
			new CharacterAppearanceFaceFeatureValue(AppearanceNosePeakLowering),
			new CharacterAppearanceFaceFeatureValue(AppearanceNoseBoneTwist),
			new CharacterAppearanceFaceFeatureValue(AppearanceEyebrowHeight),
			new CharacterAppearanceFaceFeatureValue(AppearanceEyebrowDepth),
			new CharacterAppearanceFaceFeatureValue(AppearanceCheekboneHeight),
			new CharacterAppearanceFaceFeatureValue(AppearanceCheekboneWidth),
			new CharacterAppearanceFaceFeatureValue(AppearanceCheeksWidth),
			new CharacterAppearanceFaceFeatureValue(AppearanceEyes),
			new CharacterAppearanceFaceFeatureValue(AppearanceLips),
			new CharacterAppearanceFaceFeatureValue(AppearanceJawWidth),
			new CharacterAppearanceFaceFeatureValue(AppearanceJawHeight),
			new CharacterAppearanceFaceFeatureValue(AppearanceChinLength),
			new CharacterAppearanceFaceFeatureValue(AppearanceChinPosition),
			new CharacterAppearanceFaceFeatureValue(AppearanceChinWidth),
			new CharacterAppearanceFaceFeatureValue(AppearanceChinShape),
			new CharacterAppearanceFaceFeatureValue(AppearanceNeckThickness),
			new EyeColorCode(AppearanceEyeColorCode),
			new CharacterAppearanceHair(
				new CatalogCode(AppearanceHairCode),
				new CharacterAppearanceColor(AppearanceHairPrimaryColorCode),
				new CharacterAppearanceColor(AppearanceHairHighlightColorCode)),
			CreateLayer(
				AppearanceBeardCode,
				AppearanceBeardColorCode,
				AppearanceBeardSecondaryColorCode,
				AppearanceBeardOpacity),
			CreateLayer(
				AppearanceEyebrowsCode,
				AppearanceEyebrowsColorCode,
				AppearanceEyebrowsSecondaryColorCode,
				AppearanceEyebrowsOpacity),
			CreateLayer(
				AppearanceMakeupCode,
				AppearanceMakeupColorCode,
				AppearanceMakeupSecondaryColorCode,
				AppearanceMakeupOpacity),
			CreateLayer(
				AppearanceBlushCode,
				AppearanceBlushColorCode,
				AppearanceBlushSecondaryColorCode,
				AppearanceBlushOpacity),
			CreateLayer(
				AppearanceLipstickCode,
				AppearanceLipstickColorCode,
				AppearanceLipstickSecondaryColorCode,
				AppearanceLipstickOpacity),
			CreateSkinLayer(AppearanceSkinAgeingCode, AppearanceSkinAgeingOpacity),
			CreateSkinLayer(AppearanceSkinBlemishCode, AppearanceSkinBlemishOpacity),
			CreateSkinLayer(AppearanceSkinBodyBlemishCode, AppearanceSkinBodyBlemishOpacity),
			CreateSkinLayer(AppearanceSkinComplexionCode, AppearanceSkinComplexionOpacity),
			CreateSkinLayer(AppearanceSkinSunDamageCode, AppearanceSkinSunDamageOpacity),
			CreateSkinLayer(AppearanceSkinMoleCode, AppearanceSkinMoleOpacity),
			CreateLayer(
				AppearanceChestHairCode,
				AppearanceChestHairColorCode,
				AppearanceChestHairSecondaryColorCode,
				AppearanceChestHairOpacity),
			[.. AppearanceTattooCodes.Select(static code => new CatalogCode(code))],
			CreateSkinLayer(AppearanceSkinAddBodyBlemishesCode, AppearanceSkinAddBodyBlemishesOpacity));
	}

	private static CharacterAppearanceLayer? CreateLayer(
		string? code,
		short? colorCode,
		short? secondaryColorCode,
		double? opacity)
	{
		if (code is null && colorCode is null && secondaryColorCode is null && opacity is null)
		{
			return null;
		}

		if (code is null || colorCode is null || secondaryColorCode is null || opacity is null)
		{
			throw new CharacterAppearanceInvalidException();
		}

		return new CharacterAppearanceLayer(
			new CatalogCode(code),
			new CharacterAppearanceColor(colorCode.Value),
			new CharacterAppearanceColor(secondaryColorCode.Value),
			opacity.Value);
	}

	private static CharacterAppearanceSkinLayer? CreateSkinLayer(string? code, double? opacity)
	{
		if (code is null && opacity is null)
		{
			return null;
		}

		if (code is null || opacity is null)
		{
			throw new CharacterAppearanceInvalidException();
		}

		return new CharacterAppearanceSkinLayer(new CatalogCode(code), opacity.Value);
	}
}
