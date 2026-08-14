namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;

public sealed record CharacterHeadBlend(
	FaceBlendIndex ShapeFirst,
	FaceBlendIndex ShapeSecond,
	FaceBlendIndex ShapeThird,
	FaceBlendIndex SkinFirst,
	FaceBlendIndex SkinSecond,
	FaceBlendIndex SkinThird,
	FaceMix ShapeMix,
	FaceMix SkinMix,
	FaceMix ThirdMix);
