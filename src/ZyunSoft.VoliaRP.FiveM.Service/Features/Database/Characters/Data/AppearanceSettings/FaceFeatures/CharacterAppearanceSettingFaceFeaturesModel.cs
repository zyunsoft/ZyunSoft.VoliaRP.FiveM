namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures;

public sealed record CharacterAppearanceSettingFaceFeaturesModel(
	double NoseWidth,
	double NosePeakHeight,
	double NosePeakLength,
	double NoseBoneHeight,
	double NosePeakLowering,
	double NoseBoneTwist,
	double EyebrowHeight,
	double EyebrowDepth,
	double CheekboneHeight,
	double CheekboneWidth,
	double CheeksWidth,
	double Eyes,
	double Lips,
	double JawWidth,
	double JawHeight,
	double ChinLength,
	double ChinPosition,
	double ChinWidth,
	double ChinShape,
	double NeckThickness)
{
	public static CharacterAppearanceSettingFaceFeaturesModel FromDomain(
		CharacterAppearanceSettingFaceFeatures faceFeatures)
	{
		return new CharacterAppearanceSettingFaceFeaturesModel(
			faceFeatures.NoseWidth.Value,
			faceFeatures.NosePeakHeight.Value,
			faceFeatures.NosePeakLength.Value,
			faceFeatures.NoseBoneHeight.Value,
			faceFeatures.NosePeakLowering.Value,
			faceFeatures.NoseBoneTwist.Value,
			faceFeatures.EyebrowHeight.Value,
			faceFeatures.EyebrowDepth.Value,
			faceFeatures.CheekboneHeight.Value,
			faceFeatures.CheekboneWidth.Value,
			faceFeatures.CheeksWidth.Value,
			faceFeatures.Eyes.Value,
			faceFeatures.Lips.Value,
			faceFeatures.JawWidth.Value,
			faceFeatures.JawHeight.Value,
			faceFeatures.ChinLength.Value,
			faceFeatures.ChinPosition.Value,
			faceFeatures.ChinWidth.Value,
			faceFeatures.ChinShape.Value,
			faceFeatures.NeckThickness.Value);
	}
}
