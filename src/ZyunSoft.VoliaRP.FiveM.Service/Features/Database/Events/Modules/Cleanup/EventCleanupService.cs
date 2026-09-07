using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup;

/// <summary>
/// Періодично видаляє events, що вийшли за межі notification-вікна.
/// </summary>
internal sealed class EventCleanupService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<EventCleanupOptions> cleanupOptions,
	ILogger<EventCleanupService> logger) : BackgroundService
{
	private static readonly Action<ILogger, Exception?> CleanupFailed = LoggerMessage.Define(
		LogLevel.Error,
		new EventId(1, nameof(CleanupFailed)),
		"Не вдалося очистити старі events.");

	private readonly EventCleanupOptions options = cleanupOptions.Value;

	protected override async Task ExecuteAsync(CancellationToken stoppingToken)
	{
		await RunCleanupAsync(stoppingToken);

		using PeriodicTimer timer = new(options.CleanupInterval);
		while (await timer.WaitForNextTickAsync(stoppingToken))
		{
			await RunCleanupAsync(stoppingToken);
		}
	}

	private async Task RunCleanupAsync(CancellationToken cancellationToken)
	{
		try
		{
			await using AsyncServiceScope scope = serviceScopeFactory.CreateAsyncScope();
			IEventRepository eventRepository =
				scope.ServiceProvider.GetRequiredService<IEventRepository>();

			DateTimeOffset now = DateTimeOffset.UtcNow;
			DateTimeOffset threshold = now.Subtract(options.Retention);
			await eventRepository.DeleteOlderThanAsync(threshold, now, cancellationToken);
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
