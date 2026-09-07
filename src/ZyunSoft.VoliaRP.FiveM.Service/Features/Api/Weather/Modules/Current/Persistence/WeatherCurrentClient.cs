using System.Text.Json;
using System.Text.Json.Serialization;

using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Persistence;

/// <summary>
/// Отримує поточну погоду із WeatherAPI і перетворює її у профіль гри.
/// </summary>
internal sealed class WeatherCurrentClient(
	HttpClient httpClient,
	IOptions<WeatherOptions> weatherOptions,
	JsonSerializerOptions serializerOptions)
	: WeatherApiClient(httpClient, weatherOptions, serializerOptions)
{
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
	private static readonly int[] RainCodes =
	[
		1063, 1150, 1153, 1180, 1183, 1186, 1189, 1191, 1192, 1195, 1240,
		1243, 1246
	];
	private static readonly int[] FogCodes = [1030, 1135, 1147];

	private readonly WeatherOptions options = weatherOptions.Value;

	public async Task<WeatherCurrent> GetCurrentAsync(CancellationToken cancellationToken = default)
	{
		var requestPath =
			$"current.json?key={Uri.EscapeDataString(options.ApiKey)}"
			+ $"&q={Uri.EscapeDataString(options.Location)}&aqi=no";

		WeatherApiResponse apiResponse = await GetAsync<WeatherApiResponse>(requestPath, cancellationToken);
		if (apiResponse.Current is null || apiResponse.Current.Condition is null)
		{
			throw new WeatherApiException("WeatherAPI повернув неповну відповідь.");
		}

		return CreateProfile(apiResponse.Current, DateTimeOffset.UtcNow);
	}

	private WeatherCurrent CreateProfile(CurrentWeather current, DateTimeOffset fetchedAt)
	{
		var conditionCode = current.Condition!.Code;
		var visibilityKilometers = NormalizeNonNegative(current.VisibilityKilometers);
		WeatherType weatherType = GetWeatherType(conditionCode, visibilityKilometers);
		var precipitationMillimeters = NormalizeNonNegative(current.PrecipitationMillimeters);
		var cloudCover = Clamp(NormalizeNonNegative(current.CloudPercentage) / 100d, 0d, 1d);
		var fogLevel = CalculateFogLevel(visibilityKilometers);
		WeatherPrecipitationType precipitationType = GetPrecipitationType(conditionCode);
		var isRain = precipitationType is WeatherPrecipitationType.Rain
			or WeatherPrecipitationType.FreezingRain
			or WeatherPrecipitationType.Thunderstorm;
		var isSnow = precipitationType is WeatherPrecipitationType.Snow
			or WeatherPrecipitationType.Sleet;
		var rainLevel = CalculateRainLevel(
			conditionCode,
			precipitationMillimeters,
			isRain);

		return new WeatherCurrent
		{
			Location = options.Location,
			Condition = GetCondition(conditionCode, visibilityKilometers),
			WeatherType = weatherType,
			PrecipitationType = precipitationType,
			SourceConditionCode = conditionCode,
			RainLevel = Round(rainLevel),
			GroundSnowEnabled = isSnow && current.TemperatureCelsius <= 3d,
			CloudCover = Round(cloudCover),
			VisibilityKilometers = Round(visibilityKilometers),
			WindSpeed = Round(Clamp(NormalizeNonNegative(current.WindSpeedKilometersPerHour) / 8.333333d, 0d, 12d)),
			WindSpeedKilometersPerHour = Round(NormalizeNonNegative(current.WindSpeedKilometersPerHour)),
			WindDirectionDegrees = Round(NormalizeDegrees(current.WindDirectionDegrees)),
			WindGustKilometersPerHour = Round(NormalizeNonNegative(current.WindGustKilometersPerHour)),
			TemperatureCelsius = Round(NormalizeFinite(current.TemperatureCelsius)),
			FeelsLikeCelsius = Round(NormalizeFinite(current.FeelsLikeCelsius)),
			HumidityPercentage = Round(Clamp(NormalizeNonNegative(current.HumidityPercentage), 0d, 100d)),
			PressureMillibars = Round(NormalizeNonNegative(current.PressureMillibars)),
			DewPointCelsius = Round(NormalizeFinite(current.DewPointCelsius)),
			HeatIndexCelsius = Round(NormalizeFinite(current.HeatIndexCelsius)),
			WindChillCelsius = Round(NormalizeFinite(current.WindChillCelsius)),
			UvIndex = Round(NormalizeNonNegative(current.UvIndex)),
			PrecipitationMillimeters = Round(precipitationMillimeters),
			FogLevel = Round(fogLevel),
			SourceUpdatedAt = GetSourceUpdatedAt(current.LastUpdatedEpoch, fetchedAt),
			FetchedAt = fetchedAt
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

		if (RainCodes.Contains(code))
		{
			return WeatherPrecipitationType.Rain;
		}

		return WeatherPrecipitationType.None;
	}

	private static double CalculateRainLevel(
		int conditionCode,
		double precipitationMillimeters,
		bool isRain)
	{
		if (!isRain)
		{
			return 0d;
		}

		var conditionBaseline = conditionCode switch
		{
			1276 or 1246 or 1243 or 1195 or 1191 => 0.8d,
			1273 or 1240 or 1189 or 1186 or 1201 or 1207 => 0.45d,
			1087 => 0.55d,
			_ => 0.15d
		};

		return Clamp(Math.Max(conditionBaseline, precipitationMillimeters / 8d), 0d, 1d);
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

		if (FogCodes.Contains(code) || IsLowVisibility(visibilityKilometers))
		{
			return WeatherCondition.Fog;
		}

		return code switch
		{
			1000 => WeatherCondition.Clear,
			1003 or 1006 or 1009 => WeatherCondition.Clouds,
			_ => WeatherCondition.Clear
		};
	}

	private static WeatherType GetWeatherType(int code, double visibilityKilometers)
	{
		if (code is 1279 or 1282)
		{
			return WeatherType.Blizzard;
		}

		if (ThunderstormCodes.Contains(code))
		{
			return WeatherType.Thunder;
		}

		if (code == 1117)
		{
			return WeatherType.Blizzard;
		}

		if (SnowCodes.Contains(code) || SleetCodes.Contains(code))
		{
			return code is 1069 or 1210 or 1213 or 1255 or 1249 or 1261
				? WeatherType.SnowLight
				: WeatherType.Snow;
		}

		if (RainCodes.Contains(code))
		{
			return WeatherType.Rain;
		}

		if (FreezingPrecipitationCodes.Contains(code))
		{
			return WeatherType.Rain;
		}

		if (IsLowVisibility(visibilityKilometers))
		{
			return WeatherType.Foggy;
		}

		return code switch
		{
			1030 or 1135 or 1147 => WeatherType.Foggy,
			1009 => WeatherType.Overcast,
			1003 or 1006 => WeatherType.Clouds,
			1000 => WeatherType.ExtraSunny,
			_ => WeatherType.Clear
		};
	}

	private static bool IsLowVisibility(double visibilityKilometers)
	{
		return visibilityKilometers is > 0d and < 1d;
	}

	private static double CalculateFogLevel(double visibilityKilometers)
	{
		if (visibilityKilometers <= 0d)
		{
			return 0d;
		}

		return Clamp(1d - (visibilityKilometers / 10d), 0d, 1d);
	}

	private static DateTimeOffset GetSourceUpdatedAt(long epoch, DateTimeOffset fallback)
	{
		try
		{
			return epoch > 0 ? DateTimeOffset.FromUnixTimeSeconds(epoch) : fallback;
		}
		catch (ArgumentOutOfRangeException)
		{
			return fallback;
		}
	}

	private static double NormalizeNonNegative(double value)
	{
		return double.IsFinite(value) && value >= 0d ? value : 0d;
	}

	private static double NormalizeFinite(double value)
	{
		return double.IsFinite(value) ? value : 0d;
	}

	private static double NormalizeDegrees(double value)
	{
		if (!double.IsFinite(value))
		{
			return 0d;
		}

		var normalized = value % 360d;
		return normalized < 0d ? normalized + 360d : normalized;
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
		public CurrentWeather? Current { get; init; }
	}

	private sealed class CurrentWeather
	{
		[JsonPropertyName("temp_c")]
		public double TemperatureCelsius { get; init; }

		[JsonPropertyName("condition")]
		public WeatherApiCondition? Condition { get; init; }

		[JsonPropertyName("wind_kph")]
		public double WindSpeedKilometersPerHour { get; init; }

		[JsonPropertyName("wind_degree")]
		public double WindDirectionDegrees { get; init; }

		[JsonPropertyName("gust_kph")]
		public double WindGustKilometersPerHour { get; init; }

		[JsonPropertyName("precip_mm")]
		public double PrecipitationMillimeters { get; init; }

		[JsonPropertyName("cloud")]
		public double CloudPercentage { get; init; }

		[JsonPropertyName("vis_km")]
		public double VisibilityKilometers { get; init; }

		[JsonPropertyName("feelslike_c")]
		public double FeelsLikeCelsius { get; init; }

		[JsonPropertyName("humidity")]
		public double HumidityPercentage { get; init; }

		[JsonPropertyName("pressure_mb")]
		public double PressureMillibars { get; init; }

		[JsonPropertyName("dewpoint_c")]
		public double DewPointCelsius { get; init; }

		[JsonPropertyName("heatindex_c")]
		public double HeatIndexCelsius { get; init; }

		[JsonPropertyName("windchill_c")]
		public double WindChillCelsius { get; init; }

		[JsonPropertyName("uv")]
		public double UvIndex { get; init; }

		[JsonPropertyName("last_updated_epoch")]
		public long LastUpdatedEpoch { get; init; }
	}

	private sealed class WeatherApiCondition
	{
		public int Code { get; init; }

		public string? Text { get; init; }
	}
}
