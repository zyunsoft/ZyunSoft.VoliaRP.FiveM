using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;

/// <summary>
/// Базовий виняток інфраструктурного модуля погоди.
/// </summary>
public abstract class WeatherPersistenceException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null,
	Exception? innerException = null)
	: WeatherException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(WeatherPersistenceException),
		innerException)
{
}
