namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

/// <summary>
/// Надає спільний цикл негайного та періодичного виконання фонового завдання.
/// </summary>
internal abstract class PeriodicBackgroundService(TimeSpan interval) : BackgroundService
{
	/// <summary>
	/// Виконує одне повторення фонового завдання.
	/// </summary>
	protected abstract Task ExecuteIterationAsync(CancellationToken cancellationToken);

	/// <summary>
	/// Одразу виконує завдання, а потім повторює його через заданий інтервал.
	/// </summary>
	protected async Task RunPeriodicallyAsync(CancellationToken stoppingToken)
	{
		await ExecuteIterationAsync(stoppingToken);

		using PeriodicTimer timer = new(interval);
		try
		{
			while (await timer.WaitForNextTickAsync(stoppingToken))
			{
				await ExecuteIterationAsync(stoppingToken);
			}
		}
		catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
		{
		}
	}
}
