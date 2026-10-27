namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

/// <summary>
/// Надає послідовний цикл фонового завдання з інтервалом перед першим запуском.
/// </summary>
internal abstract class PeriodicBackgroundService(TimeSpan interval) : BackgroundService
{
	/// <summary>
	/// Виконує одне повторення фонового завдання.
	/// </summary>
	protected abstract Task ExecuteIterationAsync(CancellationToken cancellationToken);
	protected virtual TimeSpan NextInterval => interval;

	/// <summary>
	/// Очікує інтервал перед кожною ітерацією, зокрема після запуску сервісу.
	/// </summary>
	protected async Task RunPeriodicallyAsync(CancellationToken stoppingToken)
	{
		try
		{
			while (!stoppingToken.IsCancellationRequested)
			{
				await Task.Delay(NextInterval, stoppingToken);
				await ExecuteIterationAsync(stoppingToken);
			}
		}
		catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
		{
		}
	}
}
