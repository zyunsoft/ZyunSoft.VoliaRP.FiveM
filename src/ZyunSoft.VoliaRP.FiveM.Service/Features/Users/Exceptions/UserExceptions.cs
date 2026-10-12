using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

/// <summary>
/// Базовий виняток фічі users.
/// </summary>
public abstract class UserException : DomainException
{
	protected UserException()
		: base(
			"user_error",
			"User",
			"Помилка користувача.",
			resourceType: typeof(UserException))
	{
	}

	protected UserException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400,
		Type? resourceType = null)
		: base(code, messageKey, defaultMessage, statusCode, resourceType ?? typeof(UserException))
	{
	}
}

/// <summary>
/// Користувача не знайдено.
/// </summary>
public sealed class UserRequiredException : UserException
{
	public UserRequiredException()
		: base(
			"user_required",
			"UserRequired",
			"Користувача не знайдено.",
			404)
	{
	}
}

/// <summary>
/// Виникає, коли запит звертається до ресурсів іншого користувача.
/// </summary>
public sealed class UserAccessDeniedException : UserException
{
	public UserAccessDeniedException()
		: base(
			"user_access_denied",
			"UserAccessDenied",
			"Немає доступу до ресурсів цього користувача.",
			403)
	{
	}
}

/// <summary>
/// Виникає, коли один з ідентифікаторів користувача відсутній.
/// </summary>
public sealed class UserIdentifierRequiredException : UserException
{
	public UserIdentifierRequiredException()
		: base(
			"user_identifier_required",
			"UserIdentifierRequired",
			"Необхідний ідентифікатор користувача.")
	{
	}
}

/// <summary>
/// Виникає, коли значення ідентифікатора користувача перевищує допустиму довжину.
/// </summary>
public sealed class UserIdentifierTooLongException : UserException
{
	public UserIdentifierTooLongException()
		: base(
			"user_identifier_too_long",
			"UserIdentifierTooLong",
			"Ідентифікатор користувача має некоректну довжину.")
	{
	}
}

/// <summary>
/// Виникає, коли один із зовнішніх ідентифікаторів уже належить іншому користувачу.
/// </summary>
public sealed class UserIdentifierAlreadyAssignedException : UserException
{
	public UserIdentifierAlreadyAssignedException()
		: base(
			"user_identifier_already_assigned",
			"UserIdentifierAlreadyAssigned",
			"Ви авторизовані під неправильними обліковими записами Cfx.re, Discord або Rockstar Games. Перевірте авторизацію та повторіть спробу.",
			409)
	{
	}
}

/// <summary>У позиції користувача вже є персонаж.</summary>
public sealed class UserCharacterSlotOccupiedException()
	: UserException(
		"user_character_slot_occupied",
		"UserCharacterSlotOccupied",
		"У вибраній позиції вже є персонаж.");

/// <summary>Позиція персонажа користувача має непідтримуване значення.</summary>
public sealed class UserCharacterSlotInvalidException()
	: UserException(
		"user_character_slot_invalid",
		"UserCharacterSlotInvalid",
		"Позиція персонажа має бути від 1 до 3.");
