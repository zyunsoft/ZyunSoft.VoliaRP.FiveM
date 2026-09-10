using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Exceptions;

/// <summary>
/// Базовий виняток параметра beard зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemBeardException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemBeardException));

/// <summary>
/// Значення параметра beard зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemBeardValueInvalidException(string propertyName)
	: CharacterAppearanceItemBeardException(
		"character_appearance_beard_value_invalid",
		"CharacterAppearanceItemBeardValueInvalid",
		"Значення параметра beard зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
