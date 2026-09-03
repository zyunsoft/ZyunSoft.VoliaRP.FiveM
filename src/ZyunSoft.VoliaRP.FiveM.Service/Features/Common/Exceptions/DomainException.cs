namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

/// <summary>
/// Базовий виняток для доменних помилок.
/// </summary>
public abstract class DomainException : Exception
{
	protected DomainException()
		: this(
			"domain_error",
			"Domain",
			"Некоректні дані або стан операції.")
	{
	}

	protected DomainException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400,
		Type? resourceType = null)
		: base(defaultMessage)
	{
		Code = code;
		MessageKey = messageKey;
		DefaultMessage = defaultMessage;
		StatusCode = statusCode;
		ResourceType = resourceType ?? typeof(DomainException);
	}

	public string Code { get; }

	public string MessageKey { get; }

	public string DefaultMessage { get; }

	public int StatusCode { get; }

	public Type ResourceType { get; }
}
