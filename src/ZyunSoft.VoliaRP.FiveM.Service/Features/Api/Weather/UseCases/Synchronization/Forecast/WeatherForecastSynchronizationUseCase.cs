using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.UseCases;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast;

/// <summary>
/// Отримує прогноз погоди та оновлює його кеш.
/// </summary>
internal sealed class WeatherForecastSynchronizationUseCase(
	WeatherForecastClient weatherForecastClient,
	WeatherForecastCache weatherForecastCache,
	PublishEventUseCase publishEvent,
	IOptions<WeatherOptions> weatherOptions,
	IOptions<WeatherForecastSynchronizationOptions> synchronizationOptions,
	ILogger<WeatherForecastSynchronizationUseCase> logger)
{
	private static readonly Action<ILogger, Exception?> ForecastSynchronizationFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(ForecastSynchronizationFailed)),
		"Не вдалося синхронізувати прогноз погоди із WeatherAPI. Буде використано останній успішний прогноз.");
	private static readonly Action<ILogger, int, double, Exception?> ForecastSynchronizationRetrying =
		LoggerMessage.Define<int, double>(
			LogLevel.Debug,
			new EventId(2, nameof(ForecastSynchronizationRetrying)),
			"Тимчасова помилка прогнозу WeatherAPI. Повторна спроба {Attempt} через {DelaySeconds} секунд.");
	private static readonly Action<ILogger, int, Exception?> ForecastCacheUpdated = LoggerMessage.Define<int>(
		LogLevel.Information,
		new EventId(3, nameof(ForecastCacheUpdated)),
		"Кеш прогнозу погоди оновлено: {Days} днів.");

	private const int MaximumAttempts = 3;
	private static readonly TimeSpan[] RetryDelays =
	[
		TimeSpan.FromSeconds(2),
		TimeSpan.FromSeconds(5),
		TimeSpan.FromSeconds(15)
	];

	private readonly WeatherOptions weatherSettings = weatherOptions.Value;
	private readonly WeatherForecastSynchronizationOptions synchronizationSettings = synchronizationOptions.Value;

	public async Task ExecuteAsync(CancellationToken cancellationToken = default)
	{
		if (string.IsNullOrWhiteSpace(weatherSettings.ApiKey))
		{
			return;
		}

		try
		{
			WeatherForecast forecast = await GetForecastWithRetryAsync(cancellationToken);
			WeatherForecast? previous = await weatherForecastCache.FindAsync(cancellationToken);

			if (!HasMeaningfulChanges(previous, forecast))
			{
				await weatherForecastCache.StoreAsync(
					forecast,
					synchronizationSettings.CacheTimeToLive,
					cancellationToken);
				return;
			}

			_ = await publishEvent.ExecuteAsync(
				new WeatherForecastUpdatedEvent
				{
					Forecast = forecast
				},
				cancellationToken: cancellationToken);

			await weatherForecastCache.StoreAsync(
				forecast,
				synchronizationSettings.CacheTimeToLive,
				cancellationToken);

			ForecastCacheUpdated(logger, forecast.Days.Count, null);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			ForecastSynchronizationFailed(logger, exception);
		}
	}

	private async Task<WeatherForecast> GetForecastWithRetryAsync(CancellationToken cancellationToken)
	{
		for (var attempt = 1; attempt <= MaximumAttempts; attempt++)
		{
			try
			{
				return await weatherForecastClient.GetForecastAsync(cancellationToken);
			}
			catch (WeatherApiException exception) when (
				exception.IsTransient
				&& attempt < MaximumAttempts)
			{
				TimeSpan delay = GetRetryDelay(exception, attempt);
				ForecastSynchronizationRetrying(
					logger,
					attempt + 1,
					delay.TotalSeconds,
					exception);

				await Task.Delay(delay, cancellationToken);
			}
		}

		throw new InvalidOperationException("WeatherAPI не повернув прогноз погоди.");
	}

	private static TimeSpan GetRetryDelay(WeatherApiException exception, int attempt)
	{
		TimeSpan delay = exception.RetryAfter ?? RetryDelays[attempt - 1];
		return delay > TimeSpan.FromSeconds(30)
			? TimeSpan.FromSeconds(30)
			: delay;
	}

	private static bool HasMeaningfulChanges(
		WeatherForecast? previous,
		WeatherForecast current)
	{
		if (previous is null
			|| !string.Equals(previous.Location, current.Location, StringComparison.Ordinal)
			|| previous.Days.Count != current.Days.Count)
		{
			return true;
		}

		for (var index = 0; index < current.Days.Count; index++)
		{
			WeatherForecastDay previousDay = previous.Days[index];
			WeatherForecastDay currentDay = current.Days[index];

			if (previousDay.Date != currentDay.Date
				|| previousDay.Condition != currentDay.Condition
				|| previousDay.WeatherType != currentDay.WeatherType
				|| previousDay.PrecipitationType != currentDay.PrecipitationType
				|| previousDay.GroundSnowEnabled != currentDay.GroundSnowEnabled
				|| !AreClose(previousDay.MinimumTemperatureCelsius, currentDay.MinimumTemperatureCelsius)
				|| !AreClose(previousDay.MaximumTemperatureCelsius, currentDay.MaximumTemperatureCelsius)
				|| !AreClose(previousDay.AverageTemperatureCelsius, currentDay.AverageTemperatureCelsius)
				|| !AreClose(previousDay.MaximumWindSpeedKilometersPerHour, currentDay.MaximumWindSpeedKilometersPerHour)
				|| !AreClose(previousDay.PrecipitationMillimeters, currentDay.PrecipitationMillimeters)
				|| !AreClose(previousDay.RainChancePercentage, currentDay.RainChancePercentage)
				|| !AreClose(previousDay.SnowChancePercentage, currentDay.SnowChancePercentage)
				|| !AreClose(previousDay.HumidityPercentage, currentDay.HumidityPercentage)
				|| !AreClose(previousDay.VisibilityKilometers, currentDay.VisibilityKilometers)
				|| !AreClose(previousDay.UvIndex, currentDay.UvIndex))
			{
				return true;
			}
		}

		return false;
	}

	private static bool AreClose(double left, double right)
	{
		return Math.Abs(left - right) < 0.01d;
	}
}
