using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Exceptions;

/// <summary>
/// Базовий виняток параметра sun damage зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingSkinSunDamageException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingSkinSunDamageException));

/// <summary>
/// Значення параметра sun damage зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSettingSkinSunDamageStyleInvalidException(string propertyName)
	: CharacterAppearanceSettingSkinSunDamageException(
		"character_appearance_skin_sun_damage_style_invalid",
		"CharacterAppearanceSettingSkinSunDamageStyleInvalid",
		"Стиль пошкодження шкіри сонцем зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
