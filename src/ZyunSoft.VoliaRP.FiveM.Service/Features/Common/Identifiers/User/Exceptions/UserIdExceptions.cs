using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора користувача.
/// </summary>
public abstract class UserIdException : DomainException
{
	protected UserIdException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(UserIdException))
	{
	}
}

/// <summary>
/// Виникає, коли ідентифікатор користувача має від'ємне значення.
/// </summary>
public sealed class UserIdNegativeException : UserIdException
{
	public UserIdNegativeException()
		: base(
			"user_id_negative",
			"UserIdNegative",
			"Ідентифікатор користувача не може бути від'ємним.")
	{
	}
}
