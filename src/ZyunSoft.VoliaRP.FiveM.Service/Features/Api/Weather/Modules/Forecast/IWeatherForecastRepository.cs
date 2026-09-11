namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast;

/// <summary>
/// Читає останній збережений прогноз погоди.
/// </summary>
public interface IWeatherForecastRepository
{
	Task<WeatherForecast?> FindAsync(CancellationToken cancellationToken = default);
}
