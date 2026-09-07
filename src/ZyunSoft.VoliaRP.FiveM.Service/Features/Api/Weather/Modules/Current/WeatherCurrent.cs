using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current;

/// <summary>
/// Нормалізована поточна погода, яку може застосувати FiveM.
/// </summary>
public sealed class WeatherCurrent
{
	public string Location { get; init; } = string.Empty;

	public WeatherCondition Condition { get; init; }

	public WeatherType WeatherType { get; init; }

	/// <summary>
	/// Нормалізований тип опадів.
	/// </summary>
	public WeatherPrecipitationType PrecipitationType { get; init; }

	public int SourceConditionCode { get; init; }

	public double RainLevel { get; init; }

	public bool GroundSnowEnabled { get; init; }

	public double CloudCover { get; init; }

	public double VisibilityKilometers { get; init; }

	public double WindSpeed { get; init; }

	public double WindSpeedKilometersPerHour { get; init; }

	public double WindDirectionDegrees { get; init; }

	public double WindGustKilometersPerHour { get; init; }

	public double TemperatureCelsius { get; init; }

	public double FeelsLikeCelsius { get; init; }

	public double HumidityPercentage { get; init; }

	public double PressureMillibars { get; init; }

	public double DewPointCelsius { get; init; }

	public double HeatIndexCelsius { get; init; }

	public double WindChillCelsius { get; init; }

	public double UvIndex { get; init; }

	public double PrecipitationMillimeters { get; init; }

	public double FogLevel { get; init; }

	public DateTimeOffset SourceUpdatedAt { get; init; }

	public DateTimeOffset FetchedAt { get; init; }
}
