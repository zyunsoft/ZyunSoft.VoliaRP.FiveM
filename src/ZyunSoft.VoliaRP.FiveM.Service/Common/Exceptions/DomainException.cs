namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

/// <summary>
/// Базовий виняток для доменних помилок.
/// </summary>
public abstract class DomainException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null,
	Exception? innerException = null) : Exception(defaultMessage, innerException)
{
	protected DomainException()
		: this(
			"domain_error",
			"Domain",
			"Некоректні дані або стан операції.")
	{
	}

	public string Code { get; } = code;

	public string MessageKey { get; } = messageKey;

	public string DefaultMessage { get; } = defaultMessage;

	public int StatusCode { get; } = statusCode;

	public Type ResourceType { get; } = resourceType ?? typeof(DomainException);
}
