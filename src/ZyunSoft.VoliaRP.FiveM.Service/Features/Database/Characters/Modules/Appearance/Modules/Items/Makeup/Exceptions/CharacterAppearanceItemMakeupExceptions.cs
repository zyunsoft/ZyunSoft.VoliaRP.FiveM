using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Exceptions;

/// <summary>
/// Базовий виняток параметра makeup зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemMakeupException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemMakeupException));

/// <summary>
/// Значення параметра makeup зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemMakeupValueInvalidException(string propertyName)
	: CharacterAppearanceItemMakeupException(
		"character_appearance_makeup_value_invalid",
		"CharacterAppearanceItemMakeupValueInvalid",
		"Значення параметра makeup зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
