using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

/// <summary>
/// Базовий виняток фічі users.
/// </summary>
public abstract class UserException : DomainException
{
	protected UserException()
	{
	}

	protected UserException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400,
		Type? resourceType = null)
		: base(code, messageKey, defaultMessage, statusCode, resourceType)
	{
	}
}
