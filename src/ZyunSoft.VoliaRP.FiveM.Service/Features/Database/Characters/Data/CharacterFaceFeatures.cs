namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Значення двадцяти параметрів обличчя GTA.
/// </summary>
public sealed record CharacterFaceFeatures(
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
	internal static CharacterFaceFeatures CreateDefault()
	{
		return new CharacterFaceFeatures(
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0);
	}
}
