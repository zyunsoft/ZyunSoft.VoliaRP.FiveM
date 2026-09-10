using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush.Exceptions;

/// <summary>
/// Базовий виняток параметра blush зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemBlushException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemBlushException));

/// <summary>
/// Значення параметра blush зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemBlushValueInvalidException(string propertyName)
	: CharacterAppearanceItemBlushException(
		"character_appearance_blush_value_invalid",
		"CharacterAppearanceItemBlushValueInvalid",
		"Значення параметра blush зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
