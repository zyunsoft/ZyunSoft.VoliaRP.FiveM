using System.Text.Json;
using System.Text.Json.Serialization;

using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.WeatherApi;

/// <summary>
/// Отримує поточну погоду із WeatherAPI і перетворює її у профіль гри.
/// </summary>
internal sealed class WeatherApiClient(
	HttpClient httpClient,
	IOptions<WeatherOptions> weatherOptions,
	JsonSerializerOptions serializerOptions)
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

	public async Task<WeatherProfile> GetCurrentAsync(CancellationToken cancellationToken = default)
	{
		var requestPath =
			$"current.json?key={Uri.EscapeDataString(options.ApiKey)}"
			+ $"&q={Uri.EscapeDataString(options.Location)}&aqi=no";

		HttpResponseMessage response;
		try
		{
			response = await httpClient.GetAsync(requestPath, cancellationToken);
		}
		catch (OperationCanceledException exception) when (!cancellationToken.IsCancellationRequested)
		{
			throw new WeatherApiException(
				"Час очікування WeatherAPI вичерпано.",
				isTransient: true,
				innerException: exception);
		}
		catch (HttpRequestException exception)
		{
			throw new WeatherApiException(
				"Не вдалося звернутися до WeatherAPI.",
				isTransient: true,
				innerException: exception);
		}

		using (response)
		{
			if (!response.IsSuccessStatusCode)
			{
				throw new WeatherApiException(
					$"WeatherAPI повернув HTTP {(int)response.StatusCode}.",
					IsTransientStatusCode((int)response.StatusCode),
					GetRetryAfter(response));
			}

			await using Stream content = await response.Content.ReadAsStreamAsync(cancellationToken);
			WeatherApiResponse? apiResponse = await JsonSerializer.DeserializeAsync<WeatherApiResponse>(
				content,
				serializerOptions,
				cancellationToken);

			if (apiResponse?.Current is null || apiResponse.Current.Condition is null)
			{
				throw new WeatherApiException("WeatherAPI повернув неповну відповідь.");
			}

			return CreateProfile(apiResponse.Current, DateTimeOffset.UtcNow);
		}
	}

	private static bool IsTransientStatusCode(int statusCode)
	{
		return statusCode is 408 or 425 or 429 or (>= 500 and <= 599);
	}

	private static TimeSpan? GetRetryAfter(HttpResponseMessage response)
	{
		if (response.Headers.RetryAfter?.Delta is TimeSpan delta && delta > TimeSpan.Zero)
		{
			return delta;
		}

		if (response.Headers.RetryAfter?.Date is DateTimeOffset date)
		{
			TimeSpan remaining = date - DateTimeOffset.UtcNow;
			return remaining > TimeSpan.Zero ? remaining : null;
		}

		return null;
	}

	private WeatherProfile CreateProfile(CurrentWeather current, DateTimeOffset fetchedAt)
	{
		var conditionCode = current.Condition!.Code;
		var visibilityKilometers = NormalizeNonNegative(current.VisibilityKilometers);
		var weatherType = GetWeatherType(conditionCode, visibilityKilometers);
		var precipitationMillimeters = NormalizeNonNegative(current.PrecipitationMillimeters);
		var cloudCover = Clamp(NormalizeNonNegative(current.CloudPercentage) / 100d, 0d, 1d);
		var fogLevel = CalculateFogLevel(visibilityKilometers);
		var precipitationType = GetPrecipitationType(conditionCode);
		var isRain = precipitationType is "rain" or "freezing_rain" or "thunderstorm";
		var isSnow = precipitationType is "snow" or "sleet";
		var rainLevel = CalculateRainLevel(
			conditionCode,
			precipitationMillimeters,
			isRain);
		var snowfallLevel = CalculateSnowfallLevel(
			conditionCode,
			precipitationMillimeters,
			isSnow);
		var groundSnowLevel = CalculateGroundSnowLevel(
			precipitationMillimeters,
			current.TemperatureCelsius,
			snowfallLevel,
			isSnow);

		return new WeatherProfile
		{
			Location = options.Location,
			Condition = current.Condition.Text ?? GetCondition(conditionCode, visibilityKilometers),
			WeatherType = weatherType,
			PrecipitationType = precipitationType,
			SourceConditionCode = conditionCode,
			RainLevel = rainLevel,
			SnowLevel = groundSnowLevel,
			SnowfallLevel = snowfallLevel,
			GroundSnowLevel = groundSnowLevel,
			GroundSnowEnabled = groundSnowLevel > 0.01d,
			CloudCover = cloudCover,
			VisibilityKilometers = visibilityKilometers,
			WindSpeed = Clamp(NormalizeNonNegative(current.WindSpeedKilometersPerHour) / 8.333333d, 0d, 12d),
			WindSpeedKilometersPerHour = NormalizeNonNegative(current.WindSpeedKilometersPerHour),
			WindDirectionDegrees = NormalizeDegrees(current.WindDirectionDegrees),
			WindGustKilometersPerHour = NormalizeNonNegative(current.WindGustKilometersPerHour),
			TemperatureCelsius = NormalizeFinite(current.TemperatureCelsius),
			FeelsLikeCelsius = NormalizeFinite(current.FeelsLikeCelsius),
			HumidityPercentage = Clamp(NormalizeNonNegative(current.HumidityPercentage), 0d, 100d),
			PressureMillibars = NormalizeNonNegative(current.PressureMillibars),
			DewPointCelsius = NormalizeFinite(current.DewPointCelsius),
			HeatIndexCelsius = NormalizeFinite(current.HeatIndexCelsius),
			WindChillCelsius = NormalizeFinite(current.WindChillCelsius),
			UvIndex = NormalizeNonNegative(current.UvIndex),
			PrecipitationMillimeters = precipitationMillimeters,
			FogLevel = fogLevel,
			SourceUpdatedAt = GetSourceUpdatedAt(current.LastUpdatedEpoch, fetchedAt),
			FetchedAt = fetchedAt
		};
	}

	private static string GetPrecipitationType(int code)
	{
		if (SnowCodes.Contains(code))
		{
			return "snow";
		}

		if (SleetCodes.Contains(code))
		{
			return "sleet";
		}

		if (ThunderstormCodes.Contains(code))
		{
			return code is 1279 or 1282 ? "snow" : "thunderstorm";
		}

		if (FreezingPrecipitationCodes.Contains(code))
		{
			return "freezing_rain";
		}

		if (RainCodes.Contains(code))
		{
			return "rain";
		}

		return "none";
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

	private static double CalculateSnowfallLevel(
		int conditionCode,
		double precipitationMillimeters,
		bool isSnow)
	{
		if (!isSnow)
		{
			return 0d;
		}

		var conditionBaseline = conditionCode switch
		{
			1117 or 1222 or 1225 or 1258 or 1282 => 0.9d,
			1216 or 1219 or 1237 or 1201 or 1207 => 0.5d,
			1069 or 1198 or 1204 or 1249 or 1252 or 1261 or 1264 => 0.2d,
			_ => 0.15d
		};

		return Clamp(Math.Max(conditionBaseline, precipitationMillimeters / 8d), 0d, 1d);
	}

	private static double CalculateGroundSnowLevel(
		double precipitationMillimeters,
		double temperatureCelsius,
		double snowfallLevel,
		bool isSnow)
	{
		if (!isSnow)
		{
			return 0d;
		}

		// WeatherAPI повертає опади за останню годину, тому не прирівнюємо
		// сам факт снігопаду до повного снігового покриву.
		var measuredAccumulation = Clamp(precipitationMillimeters / 5d, 0d, 1d);
		var conditionAccumulation = snowfallLevel >= 0.8d
			? 0.65d
			: snowfallLevel >= 0.4d
				? 0.3d
				: 0.03d;
		var freezingFactor = CalculateFreezingFactor(temperatureCelsius);

		return Clamp(
			snowfallLevel * Math.Max(measuredAccumulation, conditionAccumulation) * freezingFactor,
			0d,
			1d);
	}

	private static double CalculateFreezingFactor(double temperatureCelsius)
	{
		if (temperatureCelsius <= -3d)
		{
			return 1d;
		}

		if (temperatureCelsius <= 0d)
		{
			return 0.9d;
		}

		if (temperatureCelsius <= 1.5d)
		{
			return 0.55d;
		}

		if (temperatureCelsius <= 3d)
		{
			return 0.2d;
		}

		return 0d;
	}

	private static string GetCondition(int code, double visibilityKilometers)
	{
		if (code is 1279 or 1282)
		{
			return "thunder snow";
		}

		if (ThunderstormCodes.Contains(code))
		{
			return "thunderstorm";
		}

		if (SnowCodes.Contains(code) || SleetCodes.Contains(code))
		{
			return SleetCodes.Contains(code) ? "sleet" : "snow";
		}

		if (RainCodes.Contains(code) || FreezingPrecipitationCodes.Contains(code))
		{
			return "rain";
		}

		if (FogCodes.Contains(code) || IsLowVisibility(visibilityKilometers))
		{
			return "fog";
		}

		return code switch
		{
			1000 => "clear",
			1003 or 1006 or 1009 => "clouds",
			_ => "clear"
		};
	}

	private static string GetWeatherType(int code, double visibilityKilometers)
	{
		if (code is 1279 or 1282)
		{
			return "BLIZZARD";
		}

		if (ThunderstormCodes.Contains(code))
		{
			return "THUNDER";
		}

		if (code == 1117)
		{
			return "BLIZZARD";
		}

		if (SnowCodes.Contains(code) || SleetCodes.Contains(code))
		{
			return code is 1069 or 1210 or 1213 or 1255 or 1249 or 1261
				? "SNOWLIGHT"
				: "SNOW";
		}

		if (RainCodes.Contains(code))
		{
			return "RAIN";
		}

		if (FreezingPrecipitationCodes.Contains(code))
		{
			return "RAIN";
		}

		if (IsLowVisibility(visibilityKilometers))
		{
			return "FOGGY";
		}

		return code switch
		{
			1030 or 1135 or 1147 => "FOGGY",
			1009 => "OVERCAST",
			1003 or 1006 => "CLOUDS",
			1000 => "EXTRASUNNY",
			_ => "CLEAR"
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

	private sealed class WeatherApiResponse
	{
		public CurrentWeather? Current { get; init; }
	}

	private sealed class CurrentWeather
	{
		[JsonPropertyName("temp_c")]
		public double TemperatureCelsius { get; init; }

		[JsonPropertyName("condition")]
		public WeatherCondition? Condition { get; init; }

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

	private sealed class WeatherCondition
	{
		public int Code { get; init; }

		public string? Text { get; init; }
	}
}

internal sealed class WeatherApiException(
	string message,
	bool isTransient = false,
	TimeSpan? retryAfter = null,
	Exception? innerException = null)
	: Exception(message, innerException)
{
	public bool IsTransient { get; } = isTransient;

	public TimeSpan? RetryAfter { get; } = retryAfter;
}
