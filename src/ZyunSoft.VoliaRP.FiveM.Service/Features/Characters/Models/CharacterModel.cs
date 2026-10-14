using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>
/// Модель персонажа для збереження та відповіді сервісу.
/// </summary>
public record CharacterModel
{
	public Guid Id { get; init; }
	public string FirstName { get; init; } = string.Empty;
	public string LastName { get; init; } = string.Empty;
	public short Gender { get; init; }
	public short Status { get; init; }
	public double PositionX { get; init; }
	public double PositionY { get; init; }
	public double PositionZ { get; init; }
	public double PositionHeading { get; init; }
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
	public DateTimeOffset CreatedAt { get; init; }
	public DateTimeOffset UpdatedAt { get; init; }

	internal Character ToDomain()
	{
		CharacterAppearances appearances = CharacterAppearances.Create(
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

		return Character.Restore(
			Id,
			0,
			new CharacterName(FirstName, LastName),
			(CharacterGender)Gender,
			(CharacterStatus)Status,
			new CharacterPosition(PositionX, PositionY, PositionZ, PositionHeading),
			appearances,
			CreatedAt,
			UpdatedAt);
	}

	internal static CharacterModel FromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);
		return new CharacterModel
		{
			Id = character.Id,
			FirstName = character.Name.FirstName,
			LastName = character.Name.LastName,
			Gender = (short)character.Gender,
			Status = (short)character.Status,
			PositionX = character.Position.X,
			PositionY = character.Position.Y,
			PositionZ = character.Position.Z,
			PositionHeading = character.Position.Heading,
			AppearanceHeadShapeFirstId = character.Appearances.HeadShapeFirstId.Value,
			AppearanceHeadShapeSecondId = character.Appearances.HeadShapeSecondId.Value,
			AppearanceHeadShapeThirdId = character.Appearances.HeadShapeThirdId.Value,
			AppearanceHeadSkinFirstId = character.Appearances.HeadSkinFirstId.Value,
			AppearanceHeadSkinSecondId = character.Appearances.HeadSkinSecondId.Value,
			AppearanceHeadSkinThirdId = character.Appearances.HeadSkinThirdId.Value,
			AppearanceHeadShapeMix = character.Appearances.HeadShapeMix.Value,
			AppearanceHeadSkinMix = character.Appearances.HeadSkinMix.Value,
			AppearanceHeadThirdMix = character.Appearances.HeadThirdMix.Value,
			AppearanceNoseWidth = character.Appearances.NoseWidth.Value,
			AppearanceNosePeakHeight = character.Appearances.NosePeakHeight.Value,
			AppearanceNosePeakLength = character.Appearances.NosePeakLength.Value,
			AppearanceNoseBoneHeight = character.Appearances.NoseBoneHeight.Value,
			AppearanceNosePeakLowering = character.Appearances.NosePeakLowering.Value,
			AppearanceNoseBoneTwist = character.Appearances.NoseBoneTwist.Value,
			AppearanceEyebrowHeight = character.Appearances.EyebrowHeight.Value,
			AppearanceEyebrowDepth = character.Appearances.EyebrowDepth.Value,
			AppearanceCheekboneHeight = character.Appearances.CheekboneHeight.Value,
			AppearanceCheekboneWidth = character.Appearances.CheekboneWidth.Value,
			AppearanceCheeksWidth = character.Appearances.CheeksWidth.Value,
			AppearanceEyes = character.Appearances.Eyes.Value,
			AppearanceLips = character.Appearances.Lips.Value,
			AppearanceJawWidth = character.Appearances.JawWidth.Value,
			AppearanceJawHeight = character.Appearances.JawHeight.Value,
			AppearanceChinLength = character.Appearances.ChinLength.Value,
			AppearanceChinPosition = character.Appearances.ChinPosition.Value,
			AppearanceChinWidth = character.Appearances.ChinWidth.Value,
			AppearanceChinShape = character.Appearances.ChinShape.Value,
			AppearanceNeckThickness = character.Appearances.NeckThickness.Value,
			AppearanceEyeColorCode = character.Appearances.EyeColor.Value,
			AppearanceHairCode = character.Appearances.Hair.Code.Value,
			AppearanceHairPrimaryColorCode = character.Appearances.Hair.PrimaryColor.Value,
			AppearanceHairHighlightColorCode = character.Appearances.Hair.HighlightColor.Value,
			AppearanceBeardCode = character.Appearances.Beard?.Code.Value,
			AppearanceBeardColorCode = character.Appearances.Beard?.PrimaryColor.Value,
			AppearanceBeardSecondaryColorCode = character.Appearances.Beard?.SecondaryColor.Value,
			AppearanceBeardOpacity = character.Appearances.Beard?.Opacity,
			AppearanceEyebrowsCode = character.Appearances.Eyebrows?.Code.Value,
			AppearanceEyebrowsColorCode = character.Appearances.Eyebrows?.PrimaryColor.Value,
			AppearanceEyebrowsSecondaryColorCode = character.Appearances.Eyebrows?.SecondaryColor.Value,
			AppearanceEyebrowsOpacity = character.Appearances.Eyebrows?.Opacity,
			AppearanceMakeupCode = character.Appearances.Makeup?.Code.Value,
			AppearanceMakeupColorCode = character.Appearances.Makeup?.PrimaryColor.Value,
			AppearanceMakeupSecondaryColorCode = character.Appearances.Makeup?.SecondaryColor.Value,
			AppearanceMakeupOpacity = character.Appearances.Makeup?.Opacity,
			AppearanceBlushCode = character.Appearances.Blush?.Code.Value,
			AppearanceBlushColorCode = character.Appearances.Blush?.PrimaryColor.Value,
			AppearanceBlushSecondaryColorCode = character.Appearances.Blush?.SecondaryColor.Value,
			AppearanceBlushOpacity = character.Appearances.Blush?.Opacity,
			AppearanceLipstickCode = character.Appearances.Lipstick?.Code.Value,
			AppearanceLipstickColorCode = character.Appearances.Lipstick?.PrimaryColor.Value,
			AppearanceLipstickSecondaryColorCode = character.Appearances.Lipstick?.SecondaryColor.Value,
			AppearanceLipstickOpacity = character.Appearances.Lipstick?.Opacity,
			AppearanceSkinAgeingCode = character.Appearances.SkinAgeing?.Code.Value,
			AppearanceSkinAgeingOpacity = character.Appearances.SkinAgeing?.Opacity,
			AppearanceSkinBlemishCode = character.Appearances.SkinBlemish?.Code.Value,
			AppearanceSkinBlemishOpacity = character.Appearances.SkinBlemish?.Opacity,
			AppearanceSkinBodyBlemishCode = character.Appearances.SkinBodyBlemish?.Code.Value,
			AppearanceSkinBodyBlemishOpacity = character.Appearances.SkinBodyBlemish?.Opacity,
			AppearanceSkinAddBodyBlemishesCode = character.Appearances.SkinAddBodyBlemishes?.Code.Value,
			AppearanceSkinAddBodyBlemishesOpacity = character.Appearances.SkinAddBodyBlemishes?.Opacity,
			AppearanceSkinComplexionCode = character.Appearances.SkinComplexion?.Code.Value,
			AppearanceSkinComplexionOpacity = character.Appearances.SkinComplexion?.Opacity,
			AppearanceSkinSunDamageCode = character.Appearances.SkinSunDamage?.Code.Value,
			AppearanceSkinSunDamageOpacity = character.Appearances.SkinSunDamage?.Opacity,
			AppearanceSkinMoleCode = character.Appearances.SkinMole?.Code.Value,
			AppearanceSkinMoleOpacity = character.Appearances.SkinMole?.Opacity,
			AppearanceChestHairCode = character.Appearances.ChestHair?.Code.Value,
			AppearanceChestHairColorCode = character.Appearances.ChestHair?.PrimaryColor.Value,
			AppearanceChestHairSecondaryColorCode = character.Appearances.ChestHair?.SecondaryColor.Value,
			AppearanceChestHairOpacity = character.Appearances.ChestHair?.Opacity,
			AppearanceTattooCodes = [.. character.Appearances.Tattoos.Select(static code => code.Value)],
			CreatedAt = character.CreatedAt,
			UpdatedAt = character.UpdatedAt
		};
	}

	internal static CharacterModel FromDomain(Character character, DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(character);

		var eyeColorCode = character.GetLens() is { } lens && !lens.IsExpired(now)
			? lens.EyeColor.Value
			: character.Appearances.EyeColor.Value;

		return FromDomain(character) with
		{
			AppearanceEyeColorCode = eyeColorCode
		};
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
