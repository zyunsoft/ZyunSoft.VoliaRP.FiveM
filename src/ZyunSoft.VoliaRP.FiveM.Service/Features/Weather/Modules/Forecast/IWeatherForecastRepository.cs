namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast;

/// <summary>
/// Читає останній збережений прогноз погоди.
/// </summary>
public interface IWeatherForecastRepository
{
	Task<WeatherForecast?> FindAsync(CancellationToken cancellationToken = default);
}
