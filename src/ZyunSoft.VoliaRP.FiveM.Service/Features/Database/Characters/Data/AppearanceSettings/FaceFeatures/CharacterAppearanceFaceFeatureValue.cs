using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures;

/// <summary>
/// Значення одного параметра обличчя в діапазоні від -1 до 1.
/// </summary>
public readonly record struct CharacterAppearanceFaceFeatureValue
{
	public CharacterAppearanceFaceFeatureValue(double value)
	{
		if (!double.IsFinite(value) || value < -1 || value > 1)
		{
			throw new CharacterAppearanceFaceFeatureValueInvalidException(
				nameof(CharacterAppearanceFaceFeatureValue));
		}

		Value = value;
	}

	public static CharacterAppearanceFaceFeatureValue Zero => new(0);

	public double Value { get; }
}
