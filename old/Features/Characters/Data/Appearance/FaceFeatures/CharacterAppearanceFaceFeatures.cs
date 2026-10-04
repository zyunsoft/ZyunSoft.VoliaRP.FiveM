namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.FaceFeatures;

/// <summary>
/// Значення двадцяти параметрів обличчя GTA.
/// </summary>
public sealed record CharacterAppearanceFaceFeatures(
	CharacterAppearanceFaceFeatureValue NoseWidth,
	CharacterAppearanceFaceFeatureValue NosePeakHeight,
	CharacterAppearanceFaceFeatureValue NosePeakLength,
	CharacterAppearanceFaceFeatureValue NoseBoneHeight,
	CharacterAppearanceFaceFeatureValue NosePeakLowering,
	CharacterAppearanceFaceFeatureValue NoseBoneTwist,
	CharacterAppearanceFaceFeatureValue EyebrowHeight,
	CharacterAppearanceFaceFeatureValue EyebrowDepth,
	CharacterAppearanceFaceFeatureValue CheekboneHeight,
	CharacterAppearanceFaceFeatureValue CheekboneWidth,
	CharacterAppearanceFaceFeatureValue CheeksWidth,
	CharacterAppearanceFaceFeatureValue Eyes,
	CharacterAppearanceFaceFeatureValue Lips,
	CharacterAppearanceFaceFeatureValue JawWidth,
	CharacterAppearanceFaceFeatureValue JawHeight,
	CharacterAppearanceFaceFeatureValue ChinLength,
	CharacterAppearanceFaceFeatureValue ChinPosition,
	CharacterAppearanceFaceFeatureValue ChinWidth,
	CharacterAppearanceFaceFeatureValue ChinShape,
	CharacterAppearanceFaceFeatureValue NeckThickness)
{
	/// <summary>Початкове обличчя без зміни рис.</summary>
	public static CharacterAppearanceFaceFeatures Default { get; } = new(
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
		CharacterAppearanceFaceFeatureValue.Zero);
}
