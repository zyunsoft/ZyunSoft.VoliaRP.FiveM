using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Exceptions;

/// <summary>
/// Базовий виняток фічі погоди.
/// </summary>
public abstract class WeatherException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null,
	Exception? innerException = null)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(WeatherException),
		innerException)
{
}
