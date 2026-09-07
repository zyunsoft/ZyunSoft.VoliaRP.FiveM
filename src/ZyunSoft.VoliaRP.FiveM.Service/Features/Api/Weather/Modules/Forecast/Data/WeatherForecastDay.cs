using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Data;

/// <summary>
/// Нормалізований прогноз погоди на один день.
/// </summary>
public sealed class WeatherForecastDay
{
	public DateOnly Date { get; init; }

	public WeatherCondition Condition { get; init; }

	public WeatherType WeatherType { get; init; }

	public WeatherPrecipitationType PrecipitationType { get; init; }

	public double MinimumTemperatureCelsius { get; init; }

	public double MaximumTemperatureCelsius { get; init; }

	public double AverageTemperatureCelsius { get; init; }

	public double MaximumWindSpeedKilometersPerHour { get; init; }

	public double PrecipitationMillimeters { get; init; }

	public double RainChancePercentage { get; init; }

	public double SnowChancePercentage { get; init; }

	public double HumidityPercentage { get; init; }

	public double VisibilityKilometers { get; init; }

	public double UvIndex { get; init; }

	public bool GroundSnowEnabled { get; init; }
}
