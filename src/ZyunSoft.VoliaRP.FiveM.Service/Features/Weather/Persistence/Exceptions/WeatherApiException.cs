namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;

/// <summary>
/// Помилка отримання або читання відповіді WeatherAPI.
/// </summary>
internal sealed class WeatherApiException(
	string message,
	bool isTransient = false,
	TimeSpan? retryAfter = null,
	Exception? innerException = null)
	: WeatherPersistenceException(
		"weather_api_failure",
		"WeatherApiFailure",
		message,
		500,
		typeof(WeatherApiException),
		innerException)
{
	public bool IsTransient { get; } = isTransient;

	public TimeSpan? RetryAfter { get; } = retryAfter;
}
