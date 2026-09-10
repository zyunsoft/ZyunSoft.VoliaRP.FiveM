using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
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

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Persistence;

/// <summary>
/// Рядок typed-таблиці персонажів.
/// </summary>
internal sealed class CharacterModel
{
	public required long ItemInstanceId { get; init; }
	public required short Status { get; init; }
	public required string FirstName { get; init; }
	public required string LastName { get; init; }
	public required short Gender { get; init; }
	public required short EyeColorId { get; init; }
	public required int ChestHairStyleId { get; init; }
	public required short ChestHairColorId { get; init; }
	public required double ChestHairOpacity { get; init; }
	public required int AgeingStyleId { get; init; }
	public required double AgeingOpacity { get; init; }
	public required int BlemishStyleId { get; init; }
	public required double BlemishOpacity { get; init; }
	public required int ComplexionStyleId { get; init; }
	public required double ComplexionOpacity { get; init; }
	public required int SunDamageStyleId { get; init; }
	public required double SunDamageOpacity { get; init; }
	public required int MoleStyleId { get; init; }
	public required double MoleOpacity { get; init; }
	public required int BodyBlemishStyleId { get; init; }
	public required double BodyBlemishOpacity { get; init; }
	public required int HeadBlendShapeFirst { get; init; }
	public required int HeadBlendShapeSecond { get; init; }
	public required int HeadBlendShapeThird { get; init; }
	public required int HeadBlendSkinFirst { get; init; }
	public required int HeadBlendSkinSecond { get; init; }
	public required int HeadBlendSkinThird { get; init; }
	public required double HeadBlendShapeMix { get; init; }
	public required double HeadBlendSkinMix { get; init; }
	public required double HeadBlendThirdMix { get; init; }
	public required double FaceNoseWidth { get; init; }
	public required double FaceNosePeakHeight { get; init; }
	public required double FaceNosePeakLength { get; init; }
	public required double FaceNoseBoneHeight { get; init; }
	public required double FaceNosePeakLowering { get; init; }
	public required double FaceNoseBoneTwist { get; init; }
	public required double FaceEyebrowHeight { get; init; }
	public required double FaceEyebrowDepth { get; init; }
	public required double FaceCheekboneHeight { get; init; }
	public required double FaceCheekboneWidth { get; init; }
	public required double FaceCheeksWidth { get; init; }
	public required double FaceEyes { get; init; }
	public required double FaceLips { get; init; }
	public required double FaceJawWidth { get; init; }
	public required double FaceJawHeight { get; init; }
	public required double FaceChinLength { get; init; }
	public required double FaceChinPosition { get; init; }
	public required double FaceChinWidth { get; init; }
	public required double FaceChinShape { get; init; }
	public required double FaceNeckThickness { get; init; }
	public required DateTimeOffset CreatedAt { get; init; }
	public required DateTimeOffset UpdatedAt { get; init; }

	internal Character ToDomain()
	{
		CharacterAppearanceHeadBlendSetting headBlend = new(
			new CharacterAppearanceHeadBlendHeritage((short)HeadBlendShapeFirst),
			new CharacterAppearanceHeadBlendHeritage((short)HeadBlendShapeSecond),
			new CharacterAppearanceHeadBlendHeritage((short)HeadBlendShapeThird),
			new CharacterAppearanceHeadBlendHeritage((short)HeadBlendSkinFirst),
			new CharacterAppearanceHeadBlendHeritage((short)HeadBlendSkinSecond),
			new CharacterAppearanceHeadBlendHeritage((short)HeadBlendSkinThird),
			new CharacterAppearanceFactor(HeadBlendShapeMix),
			new CharacterAppearanceFactor(HeadBlendSkinMix),
			new CharacterAppearanceFactor(HeadBlendThirdMix));

		CharacterAppearanceFaceFeaturesSetting faceFeatures = new(
			new CharacterAppearanceFaceFeatureValue(FaceNoseWidth),
			new CharacterAppearanceFaceFeatureValue(FaceNosePeakHeight),
			new CharacterAppearanceFaceFeatureValue(FaceNosePeakLength),
			new CharacterAppearanceFaceFeatureValue(FaceNoseBoneHeight),
			new CharacterAppearanceFaceFeatureValue(FaceNosePeakLowering),
			new CharacterAppearanceFaceFeatureValue(FaceNoseBoneTwist),
			new CharacterAppearanceFaceFeatureValue(FaceEyebrowHeight),
			new CharacterAppearanceFaceFeatureValue(FaceEyebrowDepth),
			new CharacterAppearanceFaceFeatureValue(FaceCheekboneHeight),
			new CharacterAppearanceFaceFeatureValue(FaceCheekboneWidth),
			new CharacterAppearanceFaceFeatureValue(FaceCheeksWidth),
			new CharacterAppearanceFaceFeatureValue(FaceEyes),
			new CharacterAppearanceFaceFeatureValue(FaceLips),
			new CharacterAppearanceFaceFeatureValue(FaceJawWidth),
			new CharacterAppearanceFaceFeatureValue(FaceJawHeight),
			new CharacterAppearanceFaceFeatureValue(FaceChinLength),
			new CharacterAppearanceFaceFeatureValue(FaceChinPosition),
			new CharacterAppearanceFaceFeatureValue(FaceChinWidth),
			new CharacterAppearanceFaceFeatureValue(FaceChinShape),
			new CharacterAppearanceFaceFeatureValue(FaceNeckThickness));

		CharacterAppearanceSkinAgeingSetting ageing = new(
			new CharacterAppearanceSkinAgeingStyle(AgeingStyleId),
			new CharacterAppearanceFactor(AgeingOpacity));
		CharacterAppearanceSkinBlemishSetting blemish = new(
			new CharacterAppearanceSkinBlemishStyle(BlemishStyleId),
			new CharacterAppearanceFactor(BlemishOpacity));
		CharacterAppearanceSkinComplexionSetting complexion = new(
			new CharacterAppearanceSkinComplexionStyle(ComplexionStyleId),
			new CharacterAppearanceFactor(ComplexionOpacity));
		CharacterAppearanceSkinSunDamageSetting sunDamage = new(
			new CharacterAppearanceSkinSunDamageStyle(SunDamageStyleId),
			new CharacterAppearanceFactor(SunDamageOpacity));
		CharacterAppearanceSkinMoleSetting mole = new(
			new CharacterAppearanceSkinMoleStyle(MoleStyleId),
			new CharacterAppearanceFactor(MoleOpacity));
		CharacterAppearanceSkinBodyBlemishSetting bodyBlemish = new(
			new CharacterAppearanceSkinBodyBlemishStyle(BodyBlemishStyleId),
			new CharacterAppearanceFactor(BodyBlemishOpacity));

		CharacterAppearanceSkinSettings skin = new(
			ageing,
			blemish,
			bodyBlemish,
			complexion,
			sunDamage);

		CharacterAppearanceSettings settings = new(
			new CharacterAppearanceEyeColorSetting(EyeColorId),
			headBlend,
			faceFeatures,
			skin,
			mole,
			new CharacterAppearanceChestHairSetting(
				new CharacterAppearanceChestHairStyle((short)ChestHairStyleId),
				new CharacterAppearanceHairColor(ChestHairColorId),
				new CharacterAppearanceFactor(ChestHairOpacity)));

		CharacterData data = new(
			new CharacterIdentity(
				FirstName,
				LastName,
				(CharacterGender)Gender),
			(CharacterStatus)Status,
			settings,
			CreatedAt,
			UpdatedAt);

		return new Character(new ItemInstanceId(ItemInstanceId), data);
	}

	internal static CharacterModel FromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);

		CharacterData data = character.Data;
		CharacterIdentity identity = data.Identity;
		CharacterAppearanceSettings settings = data.AppearanceSettings;
		CharacterAppearanceHeadBlendSetting headBlend = settings.HeadBlend;
		CharacterAppearanceFaceFeaturesSetting face = settings.FaceFeatures;

		return new CharacterModel
		{
			ItemInstanceId = character.ItemInstanceId.Value,
			Status = (short)data.Status,
			FirstName = identity.FirstName,
			LastName = identity.LastName,
			Gender = (short)identity.Gender,
			EyeColorId = (short)settings.EyeColor.Value,
			ChestHairStyleId = settings.ChestHair.Style.Value,
			ChestHairColorId = settings.ChestHair.Color.Index,
			ChestHairOpacity = settings.ChestHair.Opacity.Value,
			AgeingStyleId = (short)settings.Skin.Ageing.Style.Value,
			AgeingOpacity = settings.Skin.Ageing.Opacity.Value,
			BlemishStyleId = (short)settings.Skin.Blemish.Style.Value,
			BlemishOpacity = settings.Skin.Blemish.Opacity.Value,
			ComplexionStyleId = (short)settings.Skin.Complexion.Style.Value,
			ComplexionOpacity = settings.Skin.Complexion.Opacity.Value,
			SunDamageStyleId = (short)settings.Skin.SunDamage.Style.Value,
			SunDamageOpacity = settings.Skin.SunDamage.Opacity.Value,
			MoleStyleId = (short)settings.Mole.Style.Value,
			MoleOpacity = settings.Mole.Opacity.Value,
			BodyBlemishStyleId = (short)settings.Skin.BodyBlemish.Style.Value,
			BodyBlemishOpacity = settings.Skin.BodyBlemish.Opacity.Value,
			HeadBlendShapeFirst = headBlend.ShapeFirst.Index,
			HeadBlendShapeSecond = headBlend.ShapeSecond.Index,
			HeadBlendShapeThird = headBlend.ShapeThird.Index,
			HeadBlendSkinFirst = headBlend.SkinFirst.Index,
			HeadBlendSkinSecond = headBlend.SkinSecond.Index,
			HeadBlendSkinThird = headBlend.SkinThird.Index,
			HeadBlendShapeMix = headBlend.ShapeMix.Value,
			HeadBlendSkinMix = headBlend.SkinMix.Value,
			HeadBlendThirdMix = headBlend.ThirdMix.Value,
			FaceNoseWidth = face.NoseWidth.Value,
			FaceNosePeakHeight = face.NosePeakHeight.Value,
			FaceNosePeakLength = face.NosePeakLength.Value,
			FaceNoseBoneHeight = face.NoseBoneHeight.Value,
			FaceNosePeakLowering = face.NosePeakLowering.Value,
			FaceNoseBoneTwist = face.NoseBoneTwist.Value,
			FaceEyebrowHeight = face.EyebrowHeight.Value,
			FaceEyebrowDepth = face.EyebrowDepth.Value,
			FaceCheekboneHeight = face.CheekboneHeight.Value,
			FaceCheekboneWidth = face.CheekboneWidth.Value,
			FaceCheeksWidth = face.CheeksWidth.Value,
			FaceEyes = face.Eyes.Value,
			FaceLips = face.Lips.Value,
			FaceJawWidth = face.JawWidth.Value,
			FaceJawHeight = face.JawHeight.Value,
			FaceChinLength = face.ChinLength.Value,
			FaceChinPosition = face.ChinPosition.Value,
			FaceChinWidth = face.ChinWidth.Value,
			FaceChinShape = face.ChinShape.Value,
			FaceNeckThickness = face.NeckThickness.Value,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}
}
