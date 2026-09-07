using System.Globalization;
using System.Text.Json.Serialization;

using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Persistence;

/// <summary>
/// Отримує денний прогноз із WeatherAPI та нормалізує його для Volia.
/// </summary>
internal sealed class WeatherForecastClient(
	HttpClient httpClient,
	IOptions<WeatherOptions> weatherOptions,
	IOptions<WeatherForecastOptions> forecastOptions,
	System.Text.Json.JsonSerializerOptions serializerOptions)
	: WeatherApiClient(httpClient, weatherOptions, serializerOptions)
{
	private readonly WeatherForecastOptions forecastSettings = forecastOptions.Value;

	private static readonly int[] ThunderstormCodes = [1087, 1273, 1276, 1279, 1282];
	private static readonly int[] SnowCodes =
	[
		1066, 1114, 1117, 1210, 1213, 1216, 1219, 1222, 1225, 1237,
		1255, 1258, 1279, 1282
	];
	private static readonly int[] SleetCodes =
	[
		1069, 1198, 1201, 1204, 1207, 1249, 1252, 1261, 1264
	];
	private static readonly int[] FreezingPrecipitationCodes = [1072, 1168, 1171, 1193];
	private static readonly int[] FogCodes = [1030, 1135, 1147];
	private static readonly int[] RainCodes =
	[
		1063, 1150, 1153, 1180, 1183, 1186, 1189, 1191, 1192, 1195, 1240,
		1243, 1246
	];

	public async Task<WeatherForecast> GetForecastAsync(CancellationToken cancellationToken = default)
	{
		var requestPath =
			$"forecast.json?key={Uri.EscapeDataString(Options.ApiKey)}"
			+ $"&q={Uri.EscapeDataString(Options.Location)}"
			+ $"&days={forecastSettings.Days}&aqi=no&alerts=no";

		WeatherApiResponse apiResponse = await GetAsync<WeatherApiResponse>(requestPath, cancellationToken);
		if (apiResponse.Forecast?.ForecastDays is not { Count: > 0 } forecastDays)
		{
			throw new WeatherApiException("WeatherAPI повернув неповний прогноз.");
		}

		return new WeatherForecast
		{
			Location = Options.Location,
			Days = [.. forecastDays.Select(CreateDay)],
			FetchedAt = DateTimeOffset.UtcNow
		};
	}

	private static WeatherForecastDay CreateDay(ForecastDay forecastDay)
	{
		if (!DateOnly.TryParseExact(
			forecastDay.Date,
			"yyyy-MM-dd",
			CultureInfo.InvariantCulture,
			DateTimeStyles.None,
			out DateOnly date)
			|| forecastDay.Day is null
			|| forecastDay.Day.Condition is null)
		{
			throw new WeatherApiException("WeatherAPI повернув некоректний день прогнозу.");
		}

		DayWeather day = forecastDay.Day;
		var conditionCode = day.Condition.Code;
		var visibilityKilometers = NormalizeNonNegative(day.AverageVisibilityKilometers);
		WeatherPrecipitationType precipitationType = GetPrecipitationType(conditionCode);
		var isSnow = precipitationType is WeatherPrecipitationType.Snow
			or WeatherPrecipitationType.Sleet;

		return new WeatherForecastDay
		{
			Date = date,
			Condition = GetCondition(conditionCode, visibilityKilometers),
			WeatherType = GetWeatherType(conditionCode, visibilityKilometers),
			PrecipitationType = precipitationType,
			MinimumTemperatureCelsius = Round(NormalizeFinite(day.MinimumTemperatureCelsius)),
			MaximumTemperatureCelsius = Round(NormalizeFinite(day.MaximumTemperatureCelsius)),
			AverageTemperatureCelsius = Round(NormalizeFinite(day.AverageTemperatureCelsius)),
			MaximumWindSpeedKilometersPerHour = Round(NormalizeNonNegative(day.MaximumWindSpeedKilometersPerHour)),
			PrecipitationMillimeters = Round(NormalizeNonNegative(day.TotalPrecipitationMillimeters)),
			RainChancePercentage = Round(Clamp(day.RainChancePercentage, 0d, 100d)),
			SnowChancePercentage = Round(Clamp(day.SnowChancePercentage, 0d, 100d)),
			HumidityPercentage = Round(Clamp(NormalizeNonNegative(day.AverageHumidityPercentage), 0d, 100d)),
			VisibilityKilometers = Round(visibilityKilometers),
			UvIndex = Round(NormalizeNonNegative(day.UvIndex)),
			GroundSnowEnabled = isSnow && day.AverageTemperatureCelsius <= 3d
		};
	}

	private static WeatherPrecipitationType GetPrecipitationType(int code)
	{
		if (SnowCodes.Contains(code))
		{
			return WeatherPrecipitationType.Snow;
		}

		if (SleetCodes.Contains(code))
		{
			return WeatherPrecipitationType.Sleet;
		}

		if (ThunderstormCodes.Contains(code))
		{
			return code is 1279 or 1282
				? WeatherPrecipitationType.Snow
				: WeatherPrecipitationType.Thunderstorm;
		}

		if (FreezingPrecipitationCodes.Contains(code))
		{
			return WeatherPrecipitationType.FreezingRain;
		}

		return RainCodes.Contains(code)
			? WeatherPrecipitationType.Rain
			: WeatherPrecipitationType.None;
	}

	private static WeatherCondition GetCondition(int code, double visibilityKilometers)
	{
		if (code is 1279 or 1282)
		{
			return WeatherCondition.ThunderSnow;
		}

		if (ThunderstormCodes.Contains(code))
		{
			return WeatherCondition.Thunderstorm;
		}

		if (SnowCodes.Contains(code) || SleetCodes.Contains(code))
		{
			return SleetCodes.Contains(code) ? WeatherCondition.Sleet : WeatherCondition.Snow;
		}

		if (RainCodes.Contains(code) || FreezingPrecipitationCodes.Contains(code))
		{
			return WeatherCondition.Rain;
		}

		if (FogCodes.Contains(code) || visibilityKilometers is > 0d and < 1d)
		{
			return WeatherCondition.Fog;
		}

		return code switch
		{
			1003 or 1006 or 1009 => WeatherCondition.Clouds,
			_ => WeatherCondition.Clear
		};
	}

	private static WeatherType GetWeatherType(int code, double visibilityKilometers)
	{
		if (code is 1279 or 1282 or 1117)
		{
			return WeatherType.Blizzard;
		}

		if (ThunderstormCodes.Contains(code))
		{
			return WeatherType.Thunder;
		}

		if (SnowCodes.Contains(code) || SleetCodes.Contains(code))
		{
			return code is 1069 or 1210 or 1213 or 1255 or 1249 or 1261
				? WeatherType.SnowLight
				: WeatherType.Snow;
		}

		if (RainCodes.Contains(code) || FreezingPrecipitationCodes.Contains(code))
		{
			return WeatherType.Rain;
		}

		if (visibilityKilometers is > 0d and < 1d || code is 1030 or 1135 or 1147)
		{
			return WeatherType.Foggy;
		}

		return code switch
		{
			1009 => WeatherType.Overcast,
			1003 or 1006 => WeatherType.Clouds,
			1000 => WeatherType.ExtraSunny,
			_ => WeatherType.Clear
		};
	}

	private static double NormalizeNonNegative(double value)
	{
		return double.IsFinite(value) && value >= 0d ? value : 0d;
	}

	private static double NormalizeFinite(double value)
	{
		return double.IsFinite(value) ? value : 0d;
	}

	private static double Clamp(double value, double minimum, double maximum)
	{
		return Math.Clamp(value, minimum, maximum);
	}

	private static double Round(double value)
	{
		return Math.Round(value, 2, MidpointRounding.AwayFromZero);
	}

	private sealed class WeatherApiResponse
	{
		public Forecast? Forecast { get; init; }
	}

	private sealed class Forecast
	{
		[JsonPropertyName("forecastday")]
		public List<ForecastDay>? ForecastDays { get; init; }
	}

	private sealed class ForecastDay
	{
		public string Date { get; init; } = string.Empty;

		public DayWeather? Day { get; init; }
	}

	private sealed class DayWeather
	{
		[JsonPropertyName("maxtemp_c")]
		public double MaximumTemperatureCelsius { get; init; }

		[JsonPropertyName("mintemp_c")]
		public double MinimumTemperatureCelsius { get; init; }

		[JsonPropertyName("avgtemp_c")]
		public double AverageTemperatureCelsius { get; init; }

		[JsonPropertyName("maxwind_kph")]
		public double MaximumWindSpeedKilometersPerHour { get; init; }

		[JsonPropertyName("totalprecip_mm")]
		public double TotalPrecipitationMillimeters { get; init; }

		[JsonPropertyName("daily_chance_of_rain")]
		public double RainChancePercentage { get; init; }

		[JsonPropertyName("daily_chance_of_snow")]
		public double SnowChancePercentage { get; init; }

		[JsonPropertyName("avghumidity")]
		public double AverageHumidityPercentage { get; init; }

		[JsonPropertyName("avgvis_km")]
		public double AverageVisibilityKilometers { get; init; }

		[JsonPropertyName("uv")]
		public double UvIndex { get; init; }

		[JsonPropertyName("condition")]
		public WeatherApiCondition? Condition { get; init; }
	}

	private sealed class WeatherApiCondition
	{
		public int Code { get; init; }

		public string? Text { get; init; }
	}
}
