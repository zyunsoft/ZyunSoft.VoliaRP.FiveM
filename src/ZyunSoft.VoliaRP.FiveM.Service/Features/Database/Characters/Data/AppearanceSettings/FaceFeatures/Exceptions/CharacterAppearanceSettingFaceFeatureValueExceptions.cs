using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.FaceFeatures.Exceptions;

/// <summary>
/// Базовий виняток значення параметра обличчя.
/// </summary>
public abstract class CharacterAppearanceSettingFaceFeatureValueException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingFaceFeatureValueException));

/// <summary>
/// Значення параметра обличчя не відповідає діапазону -1..1.
/// </summary>
public sealed class CharacterAppearanceSettingFaceFeatureValueInvalidException(string propertyName)
	: CharacterAppearanceSettingFaceFeatureValueException(
		"character_appearance_face_feature_value_invalid",
		"CharacterAppearanceSettingFaceFeatureValueInvalid",
		"Значення параметра обличчя має бути в діапазоні від -1 до 1.")
{
	public string PropertyName { get; } = propertyName;
}
