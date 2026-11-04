using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup.Presentation;

/// <summary>
/// Періодично запускає сценарій очищення застарілих подій.
/// </summary>
internal sealed class DamageHistoryCleanupBackgroundService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<DamageHistoryCleanupOptions> cleanupOptions,
	ILogger<DamageHistoryCleanupBackgroundService> logger)
	: PeriodicBackgroundService(cleanupOptions.Value.CleanupInterval)
{
	private static readonly Action<ILogger, Exception?> CleanupFailed = LoggerMessage.Define(
		LogLevel.Error,
		new EventId(1, nameof(CleanupFailed)),
		"Не вдалося очистити історію пошкоджень старшу за 7 днів.");

	protected override Task ExecuteAsync(CancellationToken stoppingToken)
	{
		return RunPeriodicallyAsync(stoppingToken);
	}

	protected override Task ExecuteIterationAsync(CancellationToken cancellationToken)
	{
		return RunCleanupAsync(cancellationToken);
	}

	private async Task RunCleanupAsync(CancellationToken cancellationToken)
	{
		try
		{
			await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
			DamageHistoryCleanupUseCase eventCleanupUseCase =
				scope.ServiceProvider.GetRequiredService<DamageHistoryCleanupUseCase>();
			await eventCleanupUseCase.ExecuteAsync(cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
		}
		catch (Exception exception)
		{
			CleanupFailed(logger, exception);
		}
	}
}
