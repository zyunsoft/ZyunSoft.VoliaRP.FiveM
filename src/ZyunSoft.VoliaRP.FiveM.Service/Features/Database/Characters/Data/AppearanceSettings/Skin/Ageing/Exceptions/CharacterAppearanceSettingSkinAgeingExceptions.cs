using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Exceptions;

/// <summary>
/// Базовий виняток параметра skin ageing зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingSkinAgeingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingSkinAgeingException));

/// <summary>
/// Значення параметра skin ageing зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSettingSkinAgeingStyleInvalidException(string propertyName)
	: CharacterAppearanceSettingSkinAgeingException(
		"character_appearance_skin_ageing_style_invalid",
		"CharacterAppearanceSettingSkinAgeingStyleInvalid",
		"Стиль старіння шкіри зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
