using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye.Exceptions;

/// <summary>
/// Базовий виняток налаштування кольору очей персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingEyeColorException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingEyeColorException));

/// <summary>
/// Значення кольору очей не відповідає відомій палітрі.
/// </summary>
public sealed class CharacterAppearanceSettingEyeColorValueInvalidException(string propertyName)
	: CharacterAppearanceSettingEyeColorException(
		"character_appearance_eye_color_setting_value_invalid",
		"CharacterAppearanceSettingEyeColorValueInvalid",
		"Значення налаштування кольору очей є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
