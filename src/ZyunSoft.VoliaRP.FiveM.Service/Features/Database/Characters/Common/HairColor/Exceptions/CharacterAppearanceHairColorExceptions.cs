using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor.Exceptions;

/// <summary>
/// Базовий виняток параметрів кольору зовнішності.
/// </summary>
public abstract class CharacterAppearanceHairColorException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceHairColorException));

/// <summary>
/// Значення параметра кольору зовнішності не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceHairColorValueInvalidException(string propertyName)
	: CharacterAppearanceHairColorException(
		"character_appearance_hair_color_value_invalid",
		"CharacterAppearanceHairColorValueInvalid",
		"Значення кольору волосся є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
