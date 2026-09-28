using System.Diagnostics.CodeAnalysis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.ChestHair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Eye;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.FaceFeatures;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.HeadBlend.Heritage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Mole;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Ageing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Ageing.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Blemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Blemish.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.BodyBlemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Complexion;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Complexion.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.SunDamage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.SunDamage.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>
/// Persistence-модель агрегата персонажа.
/// </summary>
public class CharacterModel
{
	public required long ItemInstanceId { get; init; }
	public required short Status { get; init; }
	public required string FirstName { get; init; }
	public required string LastName { get; init; }
	public required short Gender { get; init; }
	public required double PositionX { get; init; }
	public required double PositionY { get; init; }
	public required double PositionZ { get; init; }
	public required double PositionHeading { get; init; }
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

	public CharacterModel()
	{
	}

	internal Character ToDomain(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);
		if (item.Id.Value != ItemInstanceId)
		{
			throw new ArgumentException("The character item does not match the character data.", nameof(item));
		}

		CharacterAppearanceSettingHeadBlend headBlend = new(
			new CharacterAppearanceSettingHeadBlendHeritage((short)HeadBlendShapeFirst),
			new CharacterAppearanceSettingHeadBlendHeritage((short)HeadBlendShapeSecond),
			new CharacterAppearanceSettingHeadBlendHeritage((short)HeadBlendShapeThird),
			new CharacterAppearanceSettingHeadBlendHeritage((short)HeadBlendSkinFirst),
			new CharacterAppearanceSettingHeadBlendHeritage((short)HeadBlendSkinSecond),
			new CharacterAppearanceSettingHeadBlendHeritage((short)HeadBlendSkinThird),
			new CharacterAppearanceFactor(HeadBlendShapeMix),
			new CharacterAppearanceFactor(HeadBlendSkinMix),
			new CharacterAppearanceFactor(HeadBlendThirdMix));

		CharacterAppearanceSettingFaceFeatures faceFeatures = new(
			new CharacterAppearanceSettingFaceFeatureValue(FaceNoseWidth),
			new CharacterAppearanceSettingFaceFeatureValue(FaceNosePeakHeight),
			new CharacterAppearanceSettingFaceFeatureValue(FaceNosePeakLength),
			new CharacterAppearanceSettingFaceFeatureValue(FaceNoseBoneHeight),
			new CharacterAppearanceSettingFaceFeatureValue(FaceNosePeakLowering),
			new CharacterAppearanceSettingFaceFeatureValue(FaceNoseBoneTwist),
			new CharacterAppearanceSettingFaceFeatureValue(FaceEyebrowHeight),
			new CharacterAppearanceSettingFaceFeatureValue(FaceEyebrowDepth),
			new CharacterAppearanceSettingFaceFeatureValue(FaceCheekboneHeight),
			new CharacterAppearanceSettingFaceFeatureValue(FaceCheekboneWidth),
			new CharacterAppearanceSettingFaceFeatureValue(FaceCheeksWidth),
			new CharacterAppearanceSettingFaceFeatureValue(FaceEyes),
			new CharacterAppearanceSettingFaceFeatureValue(FaceLips),
			new CharacterAppearanceSettingFaceFeatureValue(FaceJawWidth),
			new CharacterAppearanceSettingFaceFeatureValue(FaceJawHeight),
			new CharacterAppearanceSettingFaceFeatureValue(FaceChinLength),
			new CharacterAppearanceSettingFaceFeatureValue(FaceChinPosition),
			new CharacterAppearanceSettingFaceFeatureValue(FaceChinWidth),
			new CharacterAppearanceSettingFaceFeatureValue(FaceChinShape),
			new CharacterAppearanceSettingFaceFeatureValue(FaceNeckThickness));

		CharacterAppearanceSettingSkinAgeing ageing = new(
			new CharacterAppearanceSettingSkinAgeingStyle(AgeingStyleId),
			new CharacterAppearanceFactor(AgeingOpacity));
		CharacterAppearanceSettingSkinBlemish blemish = new(
			new CharacterAppearanceSettingSkinBlemishStyle(BlemishStyleId),
			new CharacterAppearanceFactor(BlemishOpacity));
		CharacterAppearanceSettingSkinComplexion complexion = new(
			new CharacterAppearanceSettingSkinComplexionStyle(ComplexionStyleId),
			new CharacterAppearanceFactor(ComplexionOpacity));
		CharacterAppearanceSettingSkinSunDamage sunDamage = new(
			new CharacterAppearanceSettingSkinSunDamageStyle(SunDamageStyleId),
			new CharacterAppearanceFactor(SunDamageOpacity));
		CharacterAppearanceSettingSkinMole mole = new(
			new CharacterAppearanceSettingSkinMoleStyle(MoleStyleId),
			new CharacterAppearanceFactor(MoleOpacity));
		CharacterAppearanceSettingSkinBodyBlemish bodyBlemish = new(
			new CharacterAppearanceSettingSkinBodyBlemishStyle(BodyBlemishStyleId),
			new CharacterAppearanceFactor(BodyBlemishOpacity));

		CharacterAppearanceSettingSkin skin = new(
			ageing,
			blemish,
			bodyBlemish,
			complexion,
			sunDamage);

		CharacterAppearanceSettings settings = new(
			new CharacterAppearanceSettingEyeColor(EyeColorId),
			headBlend,
			faceFeatures,
			skin,
			mole,
			new CharacterAppearanceSettingChestHair(
				new CharacterAppearanceSettingChestHairStyle((short)ChestHairStyleId),
				new CharacterAppearanceHairColor(ChestHairColorId),
				new CharacterAppearanceFactor(ChestHairOpacity)));

		CharacterData data = new(
			new CharacterName(
				FirstName,
				LastName),
			(CharacterGender)Gender,
			(CharacterStatus)Status,
			new CharacterPosition(
				PositionX,
				PositionY,
				PositionZ,
				PositionHeading),
			settings,
			CreatedAt,
			UpdatedAt);

		return new Character(item, data);
	}

	[SetsRequiredMembers]
	protected CharacterModel(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);

		CharacterData data = character.CharacterData;
		CharacterName name = data.Name;
		CharacterAppearanceSettings settings = data.AppearanceSettings;
		CharacterAppearanceSettingHeadBlend headBlend = settings.HeadBlend;
		CharacterAppearanceSettingFaceFeatures face = settings.FaceFeatures;

		ItemInstanceId = character.ItemInstanceId.Value;
		Status = (short)data.Status;
		FirstName = name.FirstName;
		LastName = name.LastName;
		Gender = (short)data.Gender;
		PositionX = data.Position.X;
		PositionY = data.Position.Y;
		PositionZ = data.Position.Z;
		PositionHeading = data.Position.Heading;
		EyeColorId = (short)settings.EyeColor.Value;
		ChestHairStyleId = settings.ChestHair.Style.Value;
		ChestHairColorId = settings.ChestHair.Color.Index;
		ChestHairOpacity = settings.ChestHair.Opacity.Value;
		AgeingStyleId = (short)settings.Skin.Ageing.Style.Value;
		AgeingOpacity = settings.Skin.Ageing.Opacity.Value;
		BlemishStyleId = (short)settings.Skin.Blemish.Style.Value;
		BlemishOpacity = settings.Skin.Blemish.Opacity.Value;
		ComplexionStyleId = (short)settings.Skin.Complexion.Style.Value;
		ComplexionOpacity = settings.Skin.Complexion.Opacity.Value;
		SunDamageStyleId = (short)settings.Skin.SunDamage.Style.Value;
		SunDamageOpacity = settings.Skin.SunDamage.Opacity.Value;
		MoleStyleId = (short)settings.Mole.Style.Value;
		MoleOpacity = settings.Mole.Opacity.Value;
		BodyBlemishStyleId = (short)settings.Skin.BodyBlemish.Style.Value;
		BodyBlemishOpacity = settings.Skin.BodyBlemish.Opacity.Value;
		HeadBlendShapeFirst = headBlend.ShapeFirst.Index;
		HeadBlendShapeSecond = headBlend.ShapeSecond.Index;
		HeadBlendShapeThird = headBlend.ShapeThird.Index;
		HeadBlendSkinFirst = headBlend.SkinFirst.Index;
		HeadBlendSkinSecond = headBlend.SkinSecond.Index;
		HeadBlendSkinThird = headBlend.SkinThird.Index;
		HeadBlendShapeMix = headBlend.ShapeMix.Value;
		HeadBlendSkinMix = headBlend.SkinMix.Value;
		HeadBlendThirdMix = headBlend.ThirdMix.Value;
		FaceNoseWidth = face.NoseWidth.Value;
		FaceNosePeakHeight = face.NosePeakHeight.Value;
		FaceNosePeakLength = face.NosePeakLength.Value;
		FaceNoseBoneHeight = face.NoseBoneHeight.Value;
		FaceNosePeakLowering = face.NosePeakLowering.Value;
		FaceNoseBoneTwist = face.NoseBoneTwist.Value;
		FaceEyebrowHeight = face.EyebrowHeight.Value;
		FaceEyebrowDepth = face.EyebrowDepth.Value;
		FaceCheekboneHeight = face.CheekboneHeight.Value;
		FaceCheekboneWidth = face.CheekboneWidth.Value;
		FaceCheeksWidth = face.CheeksWidth.Value;
		FaceEyes = face.Eyes.Value;
		FaceLips = face.Lips.Value;
		FaceJawWidth = face.JawWidth.Value;
		FaceJawHeight = face.JawHeight.Value;
		FaceChinLength = face.ChinLength.Value;
		FaceChinPosition = face.ChinPosition.Value;
		FaceChinWidth = face.ChinWidth.Value;
		FaceChinShape = face.ChinShape.Value;
		FaceNeckThickness = face.NeckThickness.Value;
		CreatedAt = data.CreatedAt;
		UpdatedAt = data.UpdatedAt;
	}

	internal static CharacterModel FromDomain(Character character)
	{
		return new CharacterModel(character);
	}
}
