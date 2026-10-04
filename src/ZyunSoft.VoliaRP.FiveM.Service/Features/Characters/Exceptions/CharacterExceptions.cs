using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

/// <summary>
/// Базовий доменний виняток фічі персонажів.
/// </summary>
public abstract class CharacterException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(CharacterException))
{
}

/// <summary>
/// Ім’я або прізвище персонажа має некоректне значення.
/// </summary>
public sealed class CharacterNameInvalidException()
	: CharacterException(
		"character_name_invalid",
		"CharacterNameInvalid",
		"Ім’я та прізвище персонажа мають містити від 1 до 64 символів.")
{
}

/// <summary>
/// Стать персонажа не підтримується.
/// </summary>
public sealed class CharacterGenderInvalidException()
	: CharacterException(
		"character_gender_invalid",
		"CharacterGenderInvalid",
		"Стать персонажа не підтримується.")
{
}

/// <summary>
/// Параметри зовнішності персонажа виходять за допустимі межі.
/// </summary>
public sealed class CharacterAppearanceInvalidException()
	: CharacterException(
		"character_appearance_invalid",
		"CharacterAppearanceInvalid",
		"Параметри зовнішності персонажа виходять за допустимі межі.")
{
}

/// <summary>
/// Татуювання вже встановлене на персонажі.
/// </summary>
public sealed class CharacterAppearanceTattooAlreadyAddedException()
	: CharacterException(
		"character_appearance_tattoo_already_added",
		"CharacterAppearanceTattooAlreadyAdded",
		"Це татуювання вже встановлене на персонажі.")
{
}

/// <summary>
/// Стан персонажа не підтримується.
/// </summary>
public sealed class CharacterStatusInvalidException()
	: CharacterException(
		"character_status_invalid",
		"CharacterStatusInvalid",
		"Стан персонажа не підтримується.")
{
}

/// <summary>
/// Позиція або напрямок персонажа мають некоректне значення.
/// </summary>
public sealed class CharacterPositionInvalidException()
	: CharacterException(
		"character_position_invalid",
		"CharacterPositionInvalid",
		"Позиція персонажа має некоректне значення.")
{
}

/// <summary>
/// Стать персонажа можна змінювати лише під час його створення.
/// </summary>
public sealed class CharacterGenderChangeNotAllowedException()
	: CharacterException(
		"character_gender_change_not_allowed",
		"CharacterGenderChangeNotAllowed",
		"Стать персонажа можна змінювати лише під час його створення.")
{
}

/// <summary>
/// Позиція персонажа не належить до доступних слотів.
/// </summary>
public sealed class CharacterSlotInvalidException()
	: CharacterException(
		"character_slot_invalid",
		"CharacterSlotInvalid",
		"Позиція персонажа має бути від 1 до 3.")
{
}

/// <summary>
/// У вибраній позиції користувача вже є персонаж.
/// </summary>
public sealed class CharacterSlotOccupiedException()
	: CharacterException(
		"character_slot_occupied",
		"CharacterSlotOccupied",
		"У вибраній позиції вже є персонаж.")
{
}

/// <summary>
/// Персонажа не знайдено під час операції з його інвентарем.
/// </summary>
public sealed class CharacterNotFoundException()
	: CharacterException(
		"character_not_found",
		"CharacterNotFound",
		"Персонажа не знайдено.",
		404)
{
}
