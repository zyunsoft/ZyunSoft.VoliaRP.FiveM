using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye.Exceptions;

/// <summary>
/// Базовий виняток налаштування кольору очей персонажа.
/// </summary>
public abstract class CharacterAppearanceEyeColorSettingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceEyeColorSettingException));

/// <summary>
/// Значення кольору очей не відповідає відомій палітрі.
/// </summary>
public sealed class CharacterAppearanceEyeColorSettingValueInvalidException(string propertyName)
	: CharacterAppearanceEyeColorSettingException(
		"character_appearance_eye_color_setting_value_invalid",
		"CharacterAppearanceEyeColorSettingValueInvalid",
		"Значення налаштування кольору очей є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
