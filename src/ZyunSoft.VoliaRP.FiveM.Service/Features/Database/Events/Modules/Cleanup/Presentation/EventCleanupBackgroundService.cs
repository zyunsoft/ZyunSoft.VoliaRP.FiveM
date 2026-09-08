using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Presentation;

/// <summary>
/// Запускає періодичне очищення застарілих events у presentation-хості.
/// </summary>
internal sealed class EventCleanupBackgroundService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<EventOptions> eventOptions,
	IOptions<EventCleanupOptions> cleanupOptions,
	ILogger<EventCleanupBackgroundService> logger) : BackgroundService
{
	private static readonly Action<ILogger, Exception?> CleanupFailed = LoggerMessage.Define(
		LogLevel.Error,
		new EventId(1, nameof(CleanupFailed)),
		"Не вдалося очистити старі events.");

	private readonly TimeSpan retention = eventOptions.Value.Retention;
	private readonly TimeSpan cleanupInterval = cleanupOptions.Value.CleanupInterval;

	protected override async Task ExecuteAsync(CancellationToken stoppingToken)
	{
		await RunCleanupAsync(stoppingToken);

		using PeriodicTimer timer = new(cleanupInterval);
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
			DateTimeOffset threshold = now.Subtract(retention);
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
