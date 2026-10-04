using System.Text.Json;
using System.Text.Json.Serialization;

using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence;

/// <summary>
/// Отримує та нормалізує дані поточної погоди з WeatherAPI.
/// </summary>
internal sealed class WeatherCurrentClient(
	HttpClient httpClient,
	IOptions<WeatherOptions> weatherOptions,
	JsonSerializerOptions serializerOptions,
	WeatherCurrentCache weatherCurrentCache)
	: WeatherApiClient(httpClient, weatherOptions, serializerOptions),
	IWeatherCurrentRepository
{
	public async Task<WeatherCurrentObservation> GetCurrentObservationAsync(
		CancellationToken cancellationToken = default)
	{
		var requestPath =
			$"current.json?key={Uri.EscapeDataString(Options.ApiKey)}"
			+ $"&q={Uri.EscapeDataString(Options.Location)}&aqi=no";

		WeatherApiCurrentResponse apiResponse = await GetAsync<WeatherApiCurrentResponse>(
			requestPath,
			cancellationToken);
		if (apiResponse.Current is null || apiResponse.Current.Condition is null)
		{
			throw new WeatherApiException("WeatherAPI повернув неповну відповідь.");
		}

		return apiResponse.Current.ToDomain();
	}

	public Task<WeatherCurrent?> FindAsync(CancellationToken cancellationToken = default)
	{
		return weatherCurrentCache.FindAsync(cancellationToken);
	}

	public Task StoreAsync(WeatherCurrent current, CancellationToken cancellationToken = default)
	{
		return weatherCurrentCache.StoreAsync(current, cancellationToken);
	}

	/// <summary>
	/// Відповідь WeatherAPI для поточної погоди.
	/// </summary>
	private sealed class WeatherApiCurrentResponse
	{
		public WeatherApiCurrentResponse()
		{
		}

		[JsonRequired]
		[JsonPropertyName("current")]
		public WeatherApiCurrentWeather? Current { get; init; }
	}

	/// <summary>
	/// Поточні погодні показники у відповіді WeatherAPI.
	/// </summary>
	private sealed class WeatherApiCurrentWeather
	{
		public WeatherApiCurrentWeather()
		{
		}

		[JsonRequired]
		[JsonPropertyName("temp_c")]
		public double TemperatureCelsius { get; init; }

		[JsonRequired]
		[JsonPropertyName("condition")]
		public WeatherApiConditionResponse? Condition { get; init; }

		[JsonRequired]
		[JsonPropertyName("wind_kph")]
		public double WindSpeedKilometersPerHour { get; init; }

		[JsonRequired]
		[JsonPropertyName("wind_degree")]
		public double WindDirectionDegrees { get; init; }

		[JsonRequired]
		[JsonPropertyName("precip_mm")]
		public double PrecipitationMillimeters { get; init; }

		[JsonRequired]
		[JsonPropertyName("cloud")]
		public double CloudPercentage { get; init; }

		[JsonRequired]
		[JsonPropertyName("vis_km")]
		public double VisibilityKilometers { get; init; }

		[JsonRequired]
		[JsonPropertyName("feelslike_c")]
		public double FeelsLikeCelsius { get; init; }

		/// <summary>
		/// Перетворює відповідь WeatherAPI на нормалізоване спостереження погоди.
		/// </summary>
		public WeatherCurrentObservation ToDomain()
		{
			var conditionCode = Condition!.Code;
			var visibilityKilometers = NormalizeNonNegative(VisibilityKilometers);
			var precipitationMillimeters = NormalizeNonNegative(PrecipitationMillimeters);
			var cloudCover = Clamp(NormalizeNonNegative(CloudPercentage) / 100d, 0d, 1d);
			WeatherPrecipitationType precipitationType = WeatherApiConditionMapper.GetPrecipitationType(conditionCode);
			var isRain = precipitationType is WeatherPrecipitationType.Rain
				or WeatherPrecipitationType.FreezingRain
				or WeatherPrecipitationType.Thunderstorm;

			return new WeatherCurrentObservation
			{
				WeatherType = WeatherApiConditionMapper.GetPreset(conditionCode, visibilityKilometers),
				PrecipitationType = precipitationType,
				RainLevel = Round(WeatherApiConditionMapper.CalculateRainLevel(
					conditionCode,
					precipitationMillimeters,
					isRain)),
				CloudCover = Round(cloudCover),
				WindSpeedKilometersPerHour = Round(NormalizeNonNegative(WindSpeedKilometersPerHour)),
				WindDirectionDegrees = Round(NormalizeDegrees(WindDirectionDegrees)),
				TemperatureCelsius = Round(NormalizeFinite(TemperatureCelsius)),
				FeelsLikeCelsius = Round(NormalizeFinite(FeelsLikeCelsius))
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
	}
}
