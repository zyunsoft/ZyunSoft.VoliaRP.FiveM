using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Cleanup;

/// <summary>
/// Періодично видаляє підтверджені events, що вийшли за межі retention.
/// </summary>
internal sealed class EventCleanupService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<EventCleanupOptions> cleanupOptions,
	ILogger<EventCleanupService> logger) : BackgroundService
{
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

			DateTimeOffset threshold = DateTimeOffset.UtcNow.Subtract(options.Retention);
			await eventRepository.DeleteAcknowledgedOlderThanAsync(threshold, cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
		}
		catch (Exception exception)
		{
			logger.LogError(exception, "Не вдалося очистити старі підтверджені events.");
		}
	}
}
