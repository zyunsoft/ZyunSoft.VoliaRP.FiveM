using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Exceptions;

/// <summary>
/// Базовий виняток параметра tattoo зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemTattooException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemTattooException));

/// <summary>
/// Значення параметра tattoo зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemTattooValueInvalidException(string propertyName)
	: CharacterAppearanceItemTattooException(
		"character_appearance_tattoo_value_invalid",
		"CharacterAppearanceItemTattooValueInvalid",
		"Значення параметра tattoo зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
