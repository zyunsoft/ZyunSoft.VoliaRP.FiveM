using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast;

/// <summary>
/// Нормалізований прогноз погоди, який зберігається у кеші.
/// </summary>
public sealed class WeatherForecast
{
	public string Location { get; init; } = string.Empty;

	public IReadOnlyList<WeatherForecastDay> Days { get; init; } = [];

	public DateTimeOffset FetchedAt { get; init; }
}
