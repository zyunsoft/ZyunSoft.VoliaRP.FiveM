using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish.Exceptions;

/// <summary>
/// Базовий виняток параметра skin body blemish зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSkinBodyBlemishSettingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSkinBodyBlemishSettingException));

/// <summary>
/// Значення параметра skin body blemish зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSkinBodyBlemishStyleInvalidException(string propertyName)
	: CharacterAppearanceSkinBodyBlemishSettingException(
		"character_appearance_skin_body_blemish_style_invalid",
		"CharacterAppearanceSkinBodyBlemishStyleInvalid",
		"Стиль body blemish зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
