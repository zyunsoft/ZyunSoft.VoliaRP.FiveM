using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Data;

/// <summary>
/// Нормалізований прогноз погоди на один день.
/// </summary>
public sealed class WeatherForecastDay
{
	/// <summary>
	/// Отримує або задає дату прогнозу.
	/// </summary>
	public DateOnly Date { get; init; }

	/// <summary>
	/// Отримує або задає готовий для FiveM пресет погоди.
	/// </summary>
	public WeatherPreset WeatherType { get; init; }

	/// <summary>
	/// Отримує або задає мінімальну прогнозовану температуру дня у градусах Цельсія.
	/// </summary>
	public double MinimumTemperatureCelsius { get; init; }

	/// <summary>
	/// Отримує або задає максимальну прогнозовану температуру дня у градусах Цельсія.
	/// </summary>
	public double MaximumTemperatureCelsius { get; init; }
}
