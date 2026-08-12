using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Cleanup;

/// <summary>
/// Періодично видаляє підтверджені service events, що вийшли за межі retention.
/// </summary>
internal sealed class ServiceEventCleanupService(
	IServiceScopeFactory serviceScopeFactory,
	IOptions<ServiceEventCleanupOptions> cleanupOptions,
	ILogger<ServiceEventCleanupService> logger) : BackgroundService
{
	private readonly ServiceEventCleanupOptions options = cleanupOptions.Value;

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
			IServiceEventRepository serviceEventRepository =
				scope.ServiceProvider.GetRequiredService<IServiceEventRepository>();

			DateTimeOffset threshold = DateTimeOffset.UtcNow.Subtract(options.Retention);
			await serviceEventRepository.DeleteAcknowledgedOlderThanAsync(threshold, cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
		}
		catch (Exception exception)
		{
			logger.LogError(exception, "Не вдалося очистити старі підтверджені service events.");
		}
	}
}
