using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize.Presentation;

/// <summary>
/// Запускає періодичну синхронізацію поточної погоди у presentation-хості.
/// </summary>
internal sealed class WeatherCurrentSynchronizationBackgroundService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<WeatherCurrentSynchronizationOptions> synchronizationOptions,
	ILogger<WeatherCurrentSynchronizationBackgroundService> logger)
	: PeriodicBackgroundService(synchronizationOptions.Value.Interval)
{
	private static readonly Action<ILogger, Exception?> WeatherSourceUnavailable = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(WeatherSourceUnavailable)),
		"Не вдалося отримати поточну погоду з WeatherAPI; буде використано збережений або резервний профіль.");
	private static readonly Action<ILogger, WeatherPreset, double, double, Exception?> WeatherCacheUpdated =
		LoggerMessage.Define<WeatherPreset, double, double>(
			LogLevel.Information,
			new EventId(2, nameof(WeatherCacheUpdated)),
			"Поточну погоду оновлено: {WeatherType}, температура {TemperatureCelsius} °C, рівень снігу: {SnowLevel}.");
	private static readonly Action<ILogger, Exception?> WeatherSynchronizationFailed = LoggerMessage.Define(
		LogLevel.Error,
		new EventId(3, nameof(WeatherSynchronizationFailed)),
		"Не вдалося виконати ітерацію синхронізації поточної погоди.");

	protected override Task ExecuteAsync(CancellationToken stoppingToken)
	{
		return RunPeriodicallyAsync(stoppingToken);
	}

	protected override async Task ExecuteIterationAsync(CancellationToken cancellationToken)
	{
		WeatherCurrent? current;
		try
		{
			await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
			WeatherCurrentSynchronizeUseCase useCase = scope.ServiceProvider
				.GetRequiredService<WeatherCurrentSynchronizeUseCase>();

			current = await useCase.ExecuteAsync(cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (WeatherApiException exception)
		{
			WeatherSourceUnavailable(logger, exception);
			return;
		}
		catch (Exception exception)
		{
			WeatherSynchronizationFailed(logger, exception);
			return;
		}

		if (current is not null)
		{
			WeatherCacheUpdated(
				logger,
				current.WeatherType,
				current.TemperatureCelsius,
				current.SnowLevel,
				null);
		}
	}
}
