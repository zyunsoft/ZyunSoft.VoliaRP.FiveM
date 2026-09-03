using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;

/// <summary>
/// Базовий виняток набору ідентифікаторів користувача.
/// </summary>
public abstract class UserIdentifiersException : UserException
{
	protected UserIdentifiersException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(UserIdentifiersException))
	{
	}
}

/// <summary>
/// Виникає, коли один з ідентифікаторів користувача відсутній.
/// </summary>
public sealed class UserIdentifierRequiredException : UserIdentifiersException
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
public sealed class UserIdentifierTooLongException : UserIdentifiersException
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
public sealed class UserIdentifierAlreadyAssignedException : UserIdentifiersException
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
