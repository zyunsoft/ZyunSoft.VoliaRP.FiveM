using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast;

/// <summary>
/// Нормалізований прогноз погоди, який зберігається у кеші.
/// </summary>
public sealed class WeatherForecast
{
	/// <summary>
	/// Отримує або задає денні прогнози у часовому порядку.
	/// </summary>
	public IReadOnlyList<WeatherForecastDay> Days { get; init; } = [];
}
