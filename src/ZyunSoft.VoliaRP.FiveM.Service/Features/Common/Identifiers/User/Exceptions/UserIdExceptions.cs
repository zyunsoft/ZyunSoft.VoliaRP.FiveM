using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора користувача.
/// </summary>
public abstract class UserIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(code, messageKey, defaultMessage, statusCode, typeof(UserIdException))
{
}

/// <summary>
/// Виникає, коли ідентифікатор користувача не є додатним.
/// </summary>
public sealed class UserIdInvalidException : UserIdException
{
	public UserIdInvalidException()
		: base(
			"user_id_invalid",
			"UserIdInvalid",
			"Ідентифікатор користувача має бути більшим за нуль.")
	{
	}
}
