namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Features;

/// <summary>Усі стандартні morph-параметри SET_PED_FACE_FEATURE.</summary>
public sealed record CharacterFaceFeatures(
	FaceMorph NoseWidth,
	FaceMorph NosePeakHeight,
	FaceMorph NosePeakLength,
	FaceMorph NoseBoneHeight,
	FaceMorph NosePeakLowering,
	FaceMorph NoseBoneTwist,
	FaceMorph EyebrowHeight,
	FaceMorph EyebrowDepth,
	FaceMorph CheekboneHeight,
	FaceMorph CheekboneWidth,
	FaceMorph CheekWidth,
	FaceMorph EyesSize,
	FaceMorph LipsThickness,
	FaceMorph JawBoneWidth,
	FaceMorph JawBoneBackLength,
	FaceMorph ChinBoneLowering,
	FaceMorph ChinBoneLength,
	FaceMorph ChinBoneWidth,
	FaceMorph ChinDimple,
	FaceMorph NeckThickness);
