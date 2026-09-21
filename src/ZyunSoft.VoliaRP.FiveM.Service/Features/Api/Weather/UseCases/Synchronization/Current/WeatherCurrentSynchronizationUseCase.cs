using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.UseCases;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current;

/// <summary>
/// Отримує поточну погоду, оновлює кеш і повідомляє FiveM про зміни.
/// </summary>
internal sealed class WeatherCurrentSynchronizationUseCase(
	WeatherCurrentClient weatherCurrentClient,
	WeatherCurrentCache weatherCurrentCache,
	PublishEventUseCase publishEvent,
	IOptions<WeatherOptions> weatherOptions,
	IOptions<WeatherCurrentSynchronizationOptions> synchronizationOptions,
	ILogger<WeatherCurrentSynchronizationUseCase> logger)
{
	private static readonly Action<ILogger, Exception?> WeatherSynchronizationFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(WeatherSynchronizationFailed)),
		"Не вдалося синхронізувати погоду із WeatherAPI. Буде використано останній успішний профіль.");
	private static readonly Action<ILogger, Exception?> WeatherApiKeyMissing = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(2, nameof(WeatherApiKeyMissing)),
		"Погодну синхронізацію вимкнено: не налаштовано Service__Weather__ApiKey.");
	private static readonly Action<ILogger, int, double, Exception?> WeatherSynchronizationRetrying =
		LoggerMessage.Define<int, double>(
			LogLevel.Debug,
			new EventId(3, nameof(WeatherSynchronizationRetrying)),
			"Тимчасова помилка WeatherAPI. Повторна спроба {Attempt} через {DelaySeconds} секунд.");
	private static readonly Action<ILogger, WeatherType, double, bool, Exception?> WeatherCacheUpdated =
		LoggerMessage.Define<WeatherType, double, bool>(
			LogLevel.Information,
			new EventId(4, nameof(WeatherCacheUpdated)),
			"Кеш погоди оновлено: {WeatherType}, температура {TemperatureCelsius} °C, покрив снігом: {GroundSnowEnabled}.");

	private const int MaximumAttempts = 3;
	private static readonly TimeSpan[] RetryDelays =
	[
		TimeSpan.FromSeconds(2),
		TimeSpan.FromSeconds(5),
		TimeSpan.FromSeconds(15)
	];

	private readonly WeatherOptions weatherSettings = weatherOptions.Value;
	private readonly WeatherCurrentSynchronizationOptions synchronizationSettings = synchronizationOptions.Value;

	public async Task ExecuteAsync(CancellationToken cancellationToken = default)
	{
		if (string.IsNullOrWhiteSpace(weatherSettings.ApiKey))
		{
			WeatherApiKeyMissing(logger, null);
			return;
		}

		try
		{
			WeatherCurrent current = await GetCurrentWithRetryAsync(
				weatherCurrentClient,
				cancellationToken);
			WeatherCurrent? previous = await weatherCurrentCache.FindAsync(cancellationToken);

			if (!HasMeaningfulChanges(previous, current))
			{
				await weatherCurrentCache.StoreAsync(
					current,
					synchronizationSettings.CacheTimeToLive,
					cancellationToken);
				return;
			}

			_ = await publishEvent.ExecuteAsync(
				new WeatherCurrentUpdatedEvent
				{
					Current = current
				},
				cancellationToken: cancellationToken);

			await weatherCurrentCache.StoreAsync(
				current,
				synchronizationSettings.CacheTimeToLive,
				cancellationToken);

			WeatherCacheUpdated(
				logger,
				current.WeatherType,
				current.TemperatureCelsius,
				current.GroundSnowEnabled,
				null);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			WeatherSynchronizationFailed(logger, exception);
		}
	}

	private async Task<WeatherCurrent> GetCurrentWithRetryAsync(
		WeatherCurrentClient weatherCurrentClient,
		CancellationToken cancellationToken)
	{
		for (var attempt = 1; attempt <= MaximumAttempts; attempt++)
		{
			try
			{
				return await weatherCurrentClient.GetCurrentAsync(cancellationToken);
			}
			catch (WeatherApiException exception) when (
				exception.IsTransient
				&& attempt < MaximumAttempts)
			{
				TimeSpan delay = GetRetryDelay(exception, attempt);
				WeatherSynchronizationRetrying(
					logger,
					attempt + 1,
					delay.TotalSeconds,
					exception);

				await Task.Delay(delay, cancellationToken);
			}
		}

		throw new InvalidOperationException("WeatherAPI не повернув погодний профіль.");
	}

	private static TimeSpan GetRetryDelay(WeatherApiException exception, int attempt)
	{
		TimeSpan delay = exception.RetryAfter ?? RetryDelays[attempt - 1];
		return delay > TimeSpan.FromSeconds(30)
			? TimeSpan.FromSeconds(30)
			: delay;
	}

	private static bool HasMeaningfulChanges(
		WeatherCurrent? previous,
		WeatherCurrent current)
	{
		if (previous is null)
		{
			return true;
		}

		return !string.Equals(previous.Location, current.Location, StringComparison.Ordinal)
			|| previous.Condition != current.Condition
			|| previous.WeatherType != current.WeatherType
			|| previous.PrecipitationType != current.PrecipitationType
			|| previous.SourceConditionCode != current.SourceConditionCode
			|| previous.GroundSnowEnabled != current.GroundSnowEnabled
			|| !AreClose(previous.RainLevel, current.RainLevel)
			|| !AreClose(previous.CloudCover, current.CloudCover)
			|| !AreClose(previous.VisibilityKilometers, current.VisibilityKilometers)
			|| !AreClose(previous.WindSpeed, current.WindSpeed)
			|| !AreClose(previous.WindDirectionDegrees, current.WindDirectionDegrees)
			|| !AreClose(previous.WindGustKilometersPerHour, current.WindGustKilometersPerHour)
			|| !AreClose(previous.WindSpeedKilometersPerHour, current.WindSpeedKilometersPerHour)
			|| !AreClose(previous.TemperatureCelsius, current.TemperatureCelsius)
			|| !AreClose(previous.FeelsLikeCelsius, current.FeelsLikeCelsius)
			|| !AreClose(previous.HumidityPercentage, current.HumidityPercentage)
			|| !AreClose(previous.PressureMillibars, current.PressureMillibars)
			|| !AreClose(previous.DewPointCelsius, current.DewPointCelsius)
			|| !AreClose(previous.HeatIndexCelsius, current.HeatIndexCelsius)
			|| !AreClose(previous.WindChillCelsius, current.WindChillCelsius)
			|| !AreClose(previous.UvIndex, current.UvIndex)
			|| !AreClose(previous.PrecipitationMillimeters, current.PrecipitationMillimeters)
			|| !AreClose(previous.FogLevel, current.FogLevel);
	}

	private static bool AreClose(double left, double right)
	{
		return Math.Abs(left - right) < 0.01d;
	}
}
