using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;

/// <summary>
/// Базовий виняток спільних значень appearance-предметів.
/// </summary>
public abstract class CharacterAppearanceItemException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceItemException));

/// <summary>
/// Спільне значення appearance-предмета не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceItemValueInvalidException(string propertyName)
	: CharacterAppearanceItemException(
		"character_appearance_item_value_invalid",
		"CharacterAppearanceItemValueInvalid",
		"Значення appearance-предмета є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Typed-дані appearance-предмета не знайдено.
/// </summary>
public sealed class CharacterAppearanceItemRequiredException()
	: CharacterAppearanceItemException(
		"character_appearance_item_required",
		"CharacterAppearanceItemRequired",
		"Typed-дані appearance-предмета не знайдено.",
		404)
{
}
