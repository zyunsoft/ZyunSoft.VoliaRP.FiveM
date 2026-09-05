namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather;

/// <summary>
/// Нормалізований погодний профіль, який може застосувати FiveM.
/// </summary>
public sealed class WeatherProfile
{
	public string Location { get; init; } = string.Empty;

	public string Condition { get; init; } = string.Empty;

	public string WeatherType { get; init; } = string.Empty;

	/// <summary>
	/// Нормалізований тип опадів: none, rain, snow, sleet або thunderstorm.
	/// </summary>
	public string PrecipitationType { get; init; } = "none";

	public int SourceConditionCode { get; init; }

	public double RainLevel { get; init; }

	public double SnowLevel { get; init; }

	/// <summary>
	/// Інтенсивність снігопаду, незалежно від накопичення на поверхні.
	/// </summary>
	public double SnowfallLevel { get; init; }

	/// <summary>
	/// Розрахункове покриття поверхні снігом у діапазоні 0..1.
	/// </summary>
	public double GroundSnowLevel { get; init; }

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
