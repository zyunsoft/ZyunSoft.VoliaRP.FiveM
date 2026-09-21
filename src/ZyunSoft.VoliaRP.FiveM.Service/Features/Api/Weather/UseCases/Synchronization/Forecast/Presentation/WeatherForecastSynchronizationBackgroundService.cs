using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast.Presentation;

/// <summary>
/// Запускає періодичне оновлення прогнозу погоди у presentation-хості.
/// </summary>
internal sealed class WeatherForecastSynchronizationBackgroundService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<WeatherOptions> weatherOptions,
	IOptions<WeatherForecastSynchronizationOptions> synchronizationOptions,
	ILogger<WeatherForecastSynchronizationBackgroundService> logger) : BackgroundService
{
	private static readonly Action<ILogger, Exception?> WeatherApiKeyMissing = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(WeatherApiKeyMissing)),
		"Синхронізацію прогнозу вимкнено: не налаштовано Service__Weather__ApiKey.");

	private readonly WeatherOptions weatherSettings = weatherOptions.Value;
	private readonly WeatherForecastSynchronizationOptions synchronizationSettings = synchronizationOptions.Value;

	protected override async Task ExecuteAsync(CancellationToken stoppingToken)
	{
		if (string.IsNullOrWhiteSpace(weatherSettings.ApiKey))
		{
			WeatherApiKeyMissing(logger, null);
			return;
		}

		await SynchronizeAsync(stoppingToken);

		using PeriodicTimer timer = new(synchronizationSettings.Interval);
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
		await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
		WeatherForecastSynchronizationUseCase useCase = scope.ServiceProvider
			.GetRequiredService<WeatherForecastSynchronizationUseCase>();

		await useCase.ExecuteAsync(cancellationToken);
	}
}
