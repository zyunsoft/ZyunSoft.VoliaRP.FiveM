using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.ServiceErrorHandler.Exceptions;

public abstract class ServiceErrorsException : DomainException
{
	protected ServiceErrorsException()
		: base(
			"service_error",
			"Internal",
			"Внутрішня помилка Service.",
			resourceType: typeof(ServiceErrorsException))
	{
	}

	protected ServiceErrorsException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400,
		Type? resourceType = null)
		: base(code, messageKey, defaultMessage, statusCode, resourceType ?? typeof(ServiceErrorsException))
	{
	}
}
