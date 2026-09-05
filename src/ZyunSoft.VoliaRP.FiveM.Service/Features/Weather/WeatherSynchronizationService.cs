using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.WeatherApi;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather;

/// <summary>
/// Періодично отримує погоду, оновлює кеш і повідомляє FiveM про зміни.
/// </summary>
internal sealed class WeatherSynchronizationService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<WeatherOptions> weatherOptions,
	ILogger<WeatherSynchronizationService> logger) : BackgroundService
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
	private static readonly Action<ILogger, string, double, double, Exception?> WeatherCacheUpdated =
		LoggerMessage.Define<string, double, double>(
			LogLevel.Information,
			new EventId(4, nameof(WeatherCacheUpdated)),
			"Кеш погоди оновлено: {WeatherType}, температура {TemperatureCelsius} °C, покриття снігом {GroundSnowLevel}.");

	private const int MaximumAttempts = 3;
	private static readonly TimeSpan[] RetryDelays =
	[
		TimeSpan.FromSeconds(2),
		TimeSpan.FromSeconds(5),
		TimeSpan.FromSeconds(15)
	];

	private readonly WeatherOptions options = weatherOptions.Value;

	protected override async Task ExecuteAsync(CancellationToken stoppingToken)
	{
		if (string.IsNullOrWhiteSpace(options.ApiKey))
		{
			WeatherApiKeyMissing(logger, null);
			return;
		}

		await SynchronizeAsync(stoppingToken);

		using PeriodicTimer timer = new(options.SynchronizationInterval);
		try
		{
			while (await timer.WaitForNextTickAsync(stoppingToken))
			{
				await SynchronizeAsync(stoppingToken);
			}
		}
		catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
		{
		}
	}

	private async Task SynchronizeAsync(CancellationToken cancellationToken)
	{
		try
		{
			await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
			WeatherApiClient weatherApiClient = scope.ServiceProvider.GetRequiredService<WeatherApiClient>();
			WeatherCache weatherCache = scope.ServiceProvider.GetRequiredService<WeatherCache>();
			EventPublisher eventPublisher = scope.ServiceProvider.GetRequiredService<EventPublisher>();

			WeatherProfile currentProfile = await GetCurrentWithRetryAsync(
				weatherApiClient,
				cancellationToken);
			WeatherProfile? previousProfile = await weatherCache.GetCurrentAsync(cancellationToken);

			if (!HasMeaningfulChanges(previousProfile, currentProfile))
			{
				await weatherCache.StoreAsync(
					currentProfile,
					options.CacheTimeToLive,
					cancellationToken);
				return;
			}

			_ = await eventPublisher.PublishAsync(
				new WeatherProfileUpdatedEvent
				{
					Profile = currentProfile
				},
				cancellationToken: cancellationToken);

			await weatherCache.StoreAsync(
				currentProfile,
				options.CacheTimeToLive,
				cancellationToken);

			WeatherCacheUpdated(
				logger,
				currentProfile.WeatherType,
				currentProfile.TemperatureCelsius,
				currentProfile.GroundSnowLevel,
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

	private async Task<WeatherProfile> GetCurrentWithRetryAsync(
		WeatherApiClient weatherApiClient,
		CancellationToken cancellationToken)
	{
		for (var attempt = 1; attempt <= MaximumAttempts; attempt++)
		{
			try
			{
				return await weatherApiClient.GetCurrentAsync(cancellationToken);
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
		WeatherProfile? previous,
		WeatherProfile current)
	{
		if (previous is null)
		{
			return true;
		}

		return !string.Equals(previous.Location, current.Location, StringComparison.Ordinal)
			|| !string.Equals(previous.Condition, current.Condition, StringComparison.Ordinal)
			|| !string.Equals(previous.WeatherType, current.WeatherType, StringComparison.Ordinal)
			|| !string.Equals(previous.PrecipitationType, current.PrecipitationType, StringComparison.Ordinal)
			|| previous.SourceConditionCode != current.SourceConditionCode
			|| previous.GroundSnowEnabled != current.GroundSnowEnabled
			|| !AreClose(previous.RainLevel, current.RainLevel)
			|| !AreClose(previous.SnowLevel, current.SnowLevel)
			|| !AreClose(previous.SnowfallLevel, current.SnowfallLevel)
			|| !AreClose(previous.GroundSnowLevel, current.GroundSnowLevel)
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
