using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Exceptions;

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

/// <summary>
/// Це татуювання вже застосоване до персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooAlreadyAppliedException()
	: CharacterAppearanceItemTattooException(
		"character_appearance_item_tattoo_already_applied",
		"CharacterAppearanceItemTattooAlreadyApplied",
		"Це татуювання вже застосоване до персонажа.")
{
}

/// <summary>
/// Активне татуювання не знайдено в appearance-інвентарі персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooNotFoundException()
	: CharacterAppearanceItemTattooException(
		"character_appearance_item_tattoo_not_found",
		"CharacterAppearanceItemTattooNotFound",
		"Татуювання не знайдено в appearance-інвентарі персонажа.")
{
}

/// <summary>
/// Визначення предмета не належить до типу tattoo.
/// </summary>
public sealed class CharacterAppearanceItemTattooDefinitionInvalidException()
	: CharacterAppearanceItemTattooException(
		"character_appearance_item_tattoo_definition_invalid",
		"CharacterAppearanceItemTattooDefinitionInvalid",
		"Визначення предмета не належить до типу tattoo.")
{
}
