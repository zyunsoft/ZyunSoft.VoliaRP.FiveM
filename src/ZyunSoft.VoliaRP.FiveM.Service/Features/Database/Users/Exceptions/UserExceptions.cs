using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Exceptions;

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
