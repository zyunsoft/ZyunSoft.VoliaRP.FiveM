using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current;

/// <summary>
/// Готовий погодний профіль для застосування у FiveM.
/// </summary>
public sealed record WeatherCurrent
{
	private const double KilometersPerHourPerMeterPerSecond = 3.6d;
	private const double MaximumWindSpeedMetersPerSecond = 12d;
	private const double DegreesToRadians = Math.PI / 180d;

	/// <summary>
	/// Створює готовий для FiveM погодний профіль із базового спостереження.
	/// </summary>
	internal static WeatherCurrent CreateFrom(WeatherCurrentObservation observation)
	{
		ArgumentNullException.ThrowIfNull(observation);

		var isSnow = observation.PrecipitationType is WeatherPrecipitationType.Snow
			or WeatherPrecipitationType.Sleet;
		var hasSnowCover = isSnow && observation.TemperatureCelsius <= 3d;
		var windSpeedKilometersPerHour = observation.WindSpeedKilometersPerHour;
		var windSpeedMetersPerSecond = Clamp(
			windSpeedKilometersPerHour / KilometersPerHourPerMeterPerSecond,
			0d,
			MaximumWindSpeedMetersPerSecond);
		var windDirectionDegrees = ((observation.WindDirectionDegrees % 360d) + 360d) % 360d;
		var snowLevel = isSnow ? 1d : 0d;

		return new WeatherCurrent
		{
			WeatherType = observation.WeatherType,
			RainLevel = Round(observation.RainLevel),
			SnowLevel = snowLevel,
			CloudsAlpha = Round(observation.CloudCover),
			WindStrength = Round(windSpeedMetersPerSecond / MaximumWindSpeedMetersPerSecond),
			WindSpeedMetersPerSecond = Round(windSpeedMetersPerSecond),
			WindDirectionRadians = Round(windDirectionDegrees * DegreesToRadians, 4),
			DeepOceanScaler = Round(Clamp(1d + (windSpeedKilometersPerHour / 100d), 1d, 2.5d)),
			ForcePedFootstepsTracks = hasSnowCover,
			ForceVehicleTrails = hasSnowCover,
			TemperatureCelsius = Round(observation.TemperatureCelsius),
			FeelsLikeCelsius = Round(observation.FeelsLikeCelsius)
		};
	}

	private static double Clamp(double value, double minimum, double maximum)
	{
		return Math.Clamp(value, minimum, maximum);
	}

	private static double Round(double value)
	{
		return Math.Round(value, 2, MidpointRounding.AwayFromZero);
	}

	private static double Round(double value, int digits)
	{
		return Math.Round(value, digits, MidpointRounding.AwayFromZero);
	}

	/// <summary>
	/// Отримує або задає вбудований пресет погоди GTA V.
	/// </summary>
	public WeatherPreset WeatherType { get; init; }

	/// <summary>
	/// Отримує або задає інтенсивність дощу від нуля до одиниці.
	/// </summary>
	public double RainLevel { get; init; }

	/// <summary>
	/// Отримує або задає числовий рівень снігу для FiveM.
	/// </summary>
	public double SnowLevel { get; init; }

	/// <summary>
	/// Отримує або задає щільність хмар від нуля до одиниці.
	/// </summary>
	public double CloudsAlpha { get; init; }

	/// <summary>
	/// Отримує або задає силу вітру від нуля до одиниці для FiveM.
	/// </summary>
	public double WindStrength { get; init; }

	/// <summary>
	/// Отримує або задає швидкість вітру у метрах за секунду.
	/// </summary>
	public double WindSpeedMetersPerSecond { get; init; }

	/// <summary>
	/// Отримує або задає напрямок вітру у радіанах.
	/// </summary>
	public double WindDirectionRadians { get; init; }

	/// <summary>
	/// Отримує або задає коефіцієнт впливу вітру на океан.
	/// </summary>
	public double DeepOceanScaler { get; init; }

	/// <summary>
	/// Отримує або задає, чи залишати сліди від кроків на снігу.
	/// </summary>
	public bool ForcePedFootstepsTracks { get; init; }

	/// <summary>
	/// Отримує або задає, чи залишати сліди від транспорту на снігу.
	/// </summary>
	public bool ForceVehicleTrails { get; init; }

	/// <summary>
	/// Отримує або задає готову температуру для відображення у клієнтському інтерфейсі.
	/// </summary>
	public double TemperatureCelsius { get; init; }

	/// <summary>
	/// Отримує або задає готову температуру відчуття для клієнтського інтерфейсу.
	/// </summary>
	public double FeelsLikeCelsius { get; init; }
}
