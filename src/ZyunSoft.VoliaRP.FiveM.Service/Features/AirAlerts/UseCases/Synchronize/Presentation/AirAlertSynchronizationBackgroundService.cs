using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize.Presentation;

/// <summary>Періодично синхронізує тривоги, не запускаючи одночасні опитування.</summary>
internal sealed partial class AirAlertSynchronizationBackgroundService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<AirAlertSynchronizationOptions> options,
	ILogger<AirAlertSynchronizationBackgroundService> logger)
	: PeriodicBackgroundService(options.Value.Interval)
{
	protected override Task ExecuteAsync(CancellationToken stoppingToken)
	{
		return RunPeriodicallyAsync(stoppingToken);
	}

	protected override async Task ExecuteIterationAsync(CancellationToken cancellationToken)
	{
		try
		{
			await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
			AirAlertSynchronizeUseCase useCase = scope.ServiceProvider
				.GetRequiredService<AirAlertSynchronizeUseCase>();
			IReadOnlyList<AirAlertLocation>? alerts = await useCase.ExecuteAsync(cancellationToken);
			if (alerts is not null)
			{
				LogAlertsPublished(logger, alerts.Count);
			}
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			LogSynchronizationFailed(logger, exception);
		}
	}

	[LoggerMessage(
		EventId = 1,
		Level = LogLevel.Information,
		Message = "Опубліковано зміну повітряних тривог: локацій {count}.")]
	private static partial void LogAlertsPublished(ILogger logger, int count);

	[LoggerMessage(
		EventId = 2,
		Level = LogLevel.Error,
		Message = "Не вдалося синхронізувати повітряні тривоги. Попередній кеш збережено.")]
	private static partial void LogSynchronizationFailed(ILogger logger, Exception exception);
}
