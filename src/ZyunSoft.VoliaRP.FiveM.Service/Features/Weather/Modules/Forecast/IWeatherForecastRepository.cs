namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast;

/// <summary>
/// Читає та зберігає готовий прогноз погоди.
/// </summary>
public interface IWeatherForecastRepository
{
	/// <summary>
	/// Отримує та нормалізує свіжий прогноз із зовнішнього джерела.
	/// </summary>
	Task<WeatherForecast> FetchLatestAsync(CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить останній збережений прогноз погоди.
	/// </summary>
	Task<WeatherForecast?> FindAsync(CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає готовий прогноз погоди.
	/// </summary>
	Task StoreAsync(WeatherForecast forecast, CancellationToken cancellationToken = default);
}
