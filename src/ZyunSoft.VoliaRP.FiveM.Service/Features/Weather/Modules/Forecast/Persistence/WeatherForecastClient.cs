using System.Globalization;
using System.Text.Json.Serialization;

using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence;

/// <summary>
/// Отримує денний прогноз із WeatherAPI та нормалізує його для Volia.
/// </summary>
internal sealed class WeatherForecastClient(
	HttpClient httpClient,
	IOptions<WeatherOptions> weatherOptions,
	IOptions<WeatherForecastOptions> forecastOptions,
	System.Text.Json.JsonSerializerOptions serializerOptions,
	WeatherForecastCache weatherForecastCache)
	: WeatherApiClient(httpClient, weatherOptions, serializerOptions),
	IWeatherForecastRepository
{
	private readonly WeatherForecastOptions forecastSettings = forecastOptions.Value;

	public async Task<WeatherForecast> FetchLatestAsync(CancellationToken cancellationToken = default)
	{
		var requestPath =
			$"forecast.json?key={Uri.EscapeDataString(Options.ApiKey)}"
			+ $"&q={Uri.EscapeDataString(Options.Location)}"
			+ $"&days={forecastSettings.Days}&aqi=no&alerts=no";

		WeatherApiForecastResponse apiResponse = await GetAsync<WeatherApiForecastResponse>(
			requestPath,
			cancellationToken);
		if (apiResponse.Forecast?.ForecastDays is not { Count: > 0 } forecastDays)
		{
			throw new WeatherApiException("WeatherAPI повернув неповний прогноз.");
		}

		return new WeatherForecast
		{
			Days = [.. forecastDays.Select(static forecastDay => forecastDay.ToDomain())]
		};
	}

	public Task<WeatherForecast?> FindAsync(CancellationToken cancellationToken = default)
	{
		return weatherForecastCache.FindAsync(cancellationToken);
	}

	public Task StoreAsync(WeatherForecast forecast, CancellationToken cancellationToken = default)
	{
		return weatherForecastCache.StoreAsync(forecast, cancellationToken);
	}

	/// <summary>
	/// Відповідь WeatherAPI з денним прогнозом.
	/// </summary>
	private sealed class WeatherApiForecastResponse
	{
		public WeatherApiForecastResponse()
		{
		}

		[JsonRequired]
		[JsonPropertyName("forecast")]
		public WeatherApiForecast? Forecast { get; init; }
	}

	/// <summary>
	/// Дані прогнозу у відповіді WeatherAPI.
	/// </summary>
	private sealed class WeatherApiForecast
	{
		public WeatherApiForecast()
		{
		}

		[JsonRequired]
		[JsonPropertyName("forecastday")]
		public List<WeatherApiForecastDay>? ForecastDays { get; init; }
	}

	/// <summary>
	/// Дані одного прогнозованого дня WeatherAPI.
	/// </summary>
	private sealed class WeatherApiForecastDay
	{
		public WeatherApiForecastDay()
		{
		}

		[JsonRequired]
		[JsonPropertyName("date")]
		public string Date { get; init; } = string.Empty;

		[JsonRequired]
		[JsonPropertyName("day")]
		public WeatherApiForecastDayDetails? Day { get; init; }

		/// <summary>
		/// Перетворює відповідь WeatherAPI на денний погодний агрегат.
		/// </summary>
		public WeatherForecastDay ToDomain()
		{
			if (!DateOnly.TryParseExact(
				Date,
				"yyyy-MM-dd",
				CultureInfo.InvariantCulture,
				DateTimeStyles.None,
				out DateOnly date)
				|| Day is not { Condition: not null } day
				|| !double.IsFinite(day.MinimumTemperatureCelsius)
				|| !double.IsFinite(day.MaximumTemperatureCelsius)
				|| day.MinimumTemperatureCelsius > day.MaximumTemperatureCelsius)
			{
				throw new WeatherApiException("WeatherAPI повернув некоректний день прогнозу.");
			}

			var conditionCode = day.Condition.Code;
			var visibilityKilometers = NormalizeNonNegative(day.AverageVisibilityKilometers);

			return new WeatherForecastDay
			{
				Date = date,
				WeatherType = WeatherApiConditionMapper.GetPreset(conditionCode, visibilityKilometers),
				MinimumTemperatureCelsius = day.MinimumTemperatureCelsius,
				MaximumTemperatureCelsius = day.MaximumTemperatureCelsius
			};
		}

		private static double NormalizeNonNegative(double value)
		{
			return double.IsFinite(value) && value >= 0d ? value : 0d;
		}
	}

	/// <summary>
	/// Погодні показники дня у відповіді WeatherAPI.
	/// </summary>
	private sealed class WeatherApiForecastDayDetails
	{
		public WeatherApiForecastDayDetails()
		{
		}

		[JsonRequired]
		[JsonPropertyName("mintemp_c")]
		public double MinimumTemperatureCelsius { get; init; }

		[JsonRequired]
		[JsonPropertyName("maxtemp_c")]
		public double MaximumTemperatureCelsius { get; init; }

		[JsonRequired]
		[JsonPropertyName("avgvis_km")]
		public double AverageVisibilityKilometers { get; init; }

		[JsonRequired]
		[JsonPropertyName("condition")]
		public WeatherApiConditionResponse? Condition { get; init; }
	}
}
