using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Mole.Exceptions;

/// <summary>
/// Базовий виняток параметра skin mole зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSkinMoleSettingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSkinMoleSettingException));

/// <summary>
/// Значення параметра skin mole зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSkinMoleStyleInvalidException(string propertyName)
	: CharacterAppearanceSkinMoleSettingException(
		"character_appearance_skin_mole_style_invalid",
		"CharacterAppearanceSkinMoleStyleInvalid",
		"Стиль родимок і веснянок зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
