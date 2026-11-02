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
/// Дата народження персонажа виходить за допустимий вік.
/// </summary>
public sealed class CharacterDateOfBirthInvalidException()
	: CharacterException(
		"character_date_of_birth_invalid",
		"CharacterDateOfBirthInvalid",
		"Вік персонажа має бути від 0 до 100 років.")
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

/// <summary>Стартовий образ не відповідає персонажу.</summary>
public sealed class CharacterStarterOutfitInvalidException()
		: CharacterException("character_starter_outfit_invalid", "CharacterStarterOutfitInvalid",
				"Оберіть стартовий одяг для поточної статі персонажа.");

/// <summary>Аутфіт містить одяг, несумісний зі статтю персонажа.</summary>
public sealed class CharacterOutfitGenderInvalidException()
	: CharacterException(
		"character_outfit_gender_invalid",
		"CharacterOutfitGenderInvalid",
		"Комплект містить одяг, не призначений для статі цього персонажа.")
{
}

/// <summary>A command identity cannot be missing or reused for different input.</summary>
public sealed class CharacterCreationCommandInvalidException()
	: CharacterException("character_creation_command_invalid", "CharacterCreationCommandInvalid",
		"Некоректний або повторно використаний ідентифікатор збереження.", 409)
{
}

public sealed class CharacterHealthInvalidException()
	: CharacterException("character_health_invalid", "CharacterHealthInvalid", "Здоров’я персонажа має бути від 0 до 100%, а в ноці — не більше 1%.")
{
}

public sealed class CharacterInjuryStateInvalidException()
	: CharacterException("character_injury_state_invalid", "CharacterInjuryStateInvalid", "Поточний стан ушкоджень персонажа некоректний.")
{
}

public sealed class CharacterRecoveryPositionInvalidException()
	: CharacterException("character_recovery_position_invalid", "CharacterRecoveryPositionInvalid", "Позиція відновлення персонажа некоректна.")
{
}

public sealed class CharacterKnockStateInvalidException()
	: CharacterException("character_knock_state_invalid", "CharacterKnockStateInvalid", "Параметри ноку персонажа некоректні.")
{
}

public sealed class CharacterRecoveryStateInvalidException()
	: CharacterException("character_recovery_state_invalid", "CharacterRecoveryStateInvalid", "Параметри відновлення персонажа некоректні.")
{
}

public sealed class CharacterSessionInvalidException()
	: CharacterException("character_session_invalid", "CharacterSessionInvalid", "Ідентифікатор або інтервал сесії персонажа некоректний.")
{
}

public sealed class CharacterSessionConflictException()
	: CharacterException("character_session_conflict", "CharacterSessionConflict", "Ідентифікатор ігрової сесії вже використано для іншого персонажа або інтервалу.", 409)
{
}
