using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Exceptions;

/// <summary>
/// Базовий виняток параметра lipstick зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemLipstickException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemLipstickException));

/// <summary>
/// Значення параметра lipstick зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemLipstickValueInvalidException(string propertyName)
	: CharacterAppearanceItemLipstickException(
		"character_appearance_lipstick_value_invalid",
		"CharacterAppearanceItemLipstickValueInvalid",
		"Значення параметра lipstick зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
