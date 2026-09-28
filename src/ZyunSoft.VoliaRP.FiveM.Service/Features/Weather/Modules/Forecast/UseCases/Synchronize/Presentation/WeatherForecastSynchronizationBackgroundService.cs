using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.UseCases.Synchronize.Presentation;

/// <summary>
/// Запускає періодичне оновлення прогнозу погоди у presentation-хості.
/// </summary>
internal sealed class WeatherForecastSynchronizationBackgroundService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<WeatherForecastSynchronizationOptions> synchronizationOptions,
	ILogger<WeatherForecastSynchronizationBackgroundService> logger)
	: PeriodicBackgroundService(synchronizationOptions.Value.Interval)
{
	private static readonly Action<ILogger, Exception?> ForecastSynchronizationFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(ForecastSynchronizationFailed)),
		"Не вдалося виконати ітерацію синхронізації прогнозу погоди.");
	private static readonly Action<ILogger, int, Exception?> ForecastCacheUpdated = LoggerMessage.Define<int>(
		LogLevel.Information,
		new EventId(2, nameof(ForecastCacheUpdated)),
		"Кеш прогнозу погоди оновлено: {Days} днів.");

	protected override Task ExecuteAsync(CancellationToken stoppingToken)
	{
		return RunPeriodicallyAsync(stoppingToken);
	}

	protected override async Task ExecuteIterationAsync(CancellationToken cancellationToken)
	{
		try
		{
			await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
			WeatherForecastSynchronizeUseCase useCase = scope.ServiceProvider
				.GetRequiredService<WeatherForecastSynchronizeUseCase>();

			WeatherForecast? forecast = await useCase.ExecuteAsync(cancellationToken);
			if (forecast is not null)
			{
				ForecastCacheUpdated(logger, forecast.Days.Count, null);
			}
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
}
