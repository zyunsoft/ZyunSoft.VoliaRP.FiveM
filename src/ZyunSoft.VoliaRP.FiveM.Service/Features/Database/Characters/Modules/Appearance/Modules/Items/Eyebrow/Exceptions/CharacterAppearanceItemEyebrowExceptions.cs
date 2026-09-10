using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Exceptions;

/// <summary>
/// Базовий виняток параметра eyebrow зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemEyebrowException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemEyebrowException));

/// <summary>
/// Значення параметра eyebrow зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemEyebrowValueInvalidException(string propertyName)
	: CharacterAppearanceItemEyebrowException(
		"character_appearance_eyebrow_value_invalid",
		"CharacterAppearanceItemEyebrowValueInvalid",
		"Значення параметра eyebrow зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
