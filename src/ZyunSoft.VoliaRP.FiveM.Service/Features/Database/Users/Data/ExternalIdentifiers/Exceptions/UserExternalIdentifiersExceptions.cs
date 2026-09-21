using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers.Exceptions;

/// <summary>
/// Базовий виняток набору ідентифікаторів користувача.
/// </summary>
public abstract class UserExternalIdentifiersException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : UserException(code, messageKey, defaultMessage, statusCode, typeof(UserExternalIdentifiersException))
{
}

/// <summary>
/// Виникає, коли один з ідентифікаторів користувача відсутній.
/// </summary>
public sealed class UserIdentifierRequiredException : UserExternalIdentifiersException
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
/// Виникає, коли для створення користувача відсутній ідентифікатор Cfx.re/FiveM.
/// </summary>
public sealed class UserFiveMIdentifierRequiredException : UserExternalIdentifiersException
{
	public UserFiveMIdentifierRequiredException()
		: base(
			"user_fivem_identifier_required",
			"UserFiveMIdentifierRequired",
			"Увійдіть у свій обліковий запис Cfx.re і повторіть спробу.")
	{
	}
}

/// <summary>
/// Виникає, коли для створення користувача відсутній ідентифікатор Discord.
/// </summary>
public sealed class UserDiscordIdentifierRequiredException : UserExternalIdentifiersException
{
	public UserDiscordIdentifierRequiredException()
		: base(
			"user_discord_identifier_required",
			"UserDiscordIdentifierRequired",
			"Прив’яжіть Discord до свого облікового запису Cfx.re: https://portal.cfx.re/account/linked-accounts та повторіть спробу.")
	{
	}
}

/// <summary>
/// Виникає, коли значення ідентифікатора користувача перевищує допустиму довжину.
/// </summary>
public sealed class UserIdentifierTooLongException : UserExternalIdentifiersException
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
public sealed class UserIdentifierAlreadyAssignedException : UserExternalIdentifiersException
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
