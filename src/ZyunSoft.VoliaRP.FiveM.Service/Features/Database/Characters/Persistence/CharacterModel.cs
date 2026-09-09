using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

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
		CharacterHeadBlend headBlend = new(
			HeadBlendShapeFirst,
			HeadBlendShapeSecond,
			HeadBlendShapeThird,
			HeadBlendSkinFirst,
			HeadBlendSkinSecond,
			HeadBlendSkinThird,
			HeadBlendShapeMix,
			HeadBlendSkinMix,
			HeadBlendThirdMix);

		CharacterFaceFeatures faceFeatures = new(
			FaceNoseWidth,
			FaceNosePeakHeight,
			FaceNosePeakLength,
			FaceNoseBoneHeight,
			FaceNosePeakLowering,
			FaceNoseBoneTwist,
			FaceEyebrowHeight,
			FaceEyebrowDepth,
			FaceCheekboneHeight,
			FaceCheekboneWidth,
			FaceCheeksWidth,
			FaceEyes,
			FaceLips,
			FaceJawWidth,
			FaceJawHeight,
			FaceChinLength,
			FaceChinPosition,
			FaceChinWidth,
			FaceChinShape,
			FaceNeckThickness);

		CharacterData data = new(
			(CharacterStatus)Status,
			FirstName,
			LastName,
			(CharacterGender)Gender,
			headBlend,
			faceFeatures,
			CreatedAt,
			UpdatedAt);

		return new Character(new ItemInstanceId(ItemInstanceId), data);
	}

	internal static CharacterModel FromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);

		CharacterData data = character.Data;
		CharacterHeadBlend headBlend = data.HeadBlend;
		CharacterFaceFeatures face = data.FaceFeatures;

		return new CharacterModel
		{
			ItemInstanceId = character.ItemInstanceId.Value,
			Status = (short)data.Status,
			FirstName = data.FirstName,
			LastName = data.LastName,
			Gender = (short)data.Gender,
			HeadBlendShapeFirst = headBlend.ShapeFirst,
			HeadBlendShapeSecond = headBlend.ShapeSecond,
			HeadBlendShapeThird = headBlend.ShapeThird,
			HeadBlendSkinFirst = headBlend.SkinFirst,
			HeadBlendSkinSecond = headBlend.SkinSecond,
			HeadBlendSkinThird = headBlend.SkinThird,
			HeadBlendShapeMix = headBlend.ShapeMix,
			HeadBlendSkinMix = headBlend.SkinMix,
			HeadBlendThirdMix = headBlend.ThirdMix,
			FaceNoseWidth = face.NoseWidth,
			FaceNosePeakHeight = face.NosePeakHeight,
			FaceNosePeakLength = face.NosePeakLength,
			FaceNoseBoneHeight = face.NoseBoneHeight,
			FaceNosePeakLowering = face.NosePeakLowering,
			FaceNoseBoneTwist = face.NoseBoneTwist,
			FaceEyebrowHeight = face.EyebrowHeight,
			FaceEyebrowDepth = face.EyebrowDepth,
			FaceCheekboneHeight = face.CheekboneHeight,
			FaceCheekboneWidth = face.CheekboneWidth,
			FaceCheeksWidth = face.CheeksWidth,
			FaceEyes = face.Eyes,
			FaceLips = face.Lips,
			FaceJawWidth = face.JawWidth,
			FaceJawHeight = face.JawHeight,
			FaceChinLength = face.ChinLength,
			FaceChinPosition = face.ChinPosition,
			FaceChinWidth = face.ChinWidth,
			FaceChinShape = face.ChinShape,
			FaceNeckThickness = face.NeckThickness,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}
}
