namespace ZyunSoft.VoliaRP.FiveM.Service.Common;

/// <summary>
/// Виконує кілька операцій як одну атомарну операцію.
/// </summary>
public interface IUnitOfWork
{
	Task ExecuteAsync(
		Func<CancellationToken, Task> operation,
		CancellationToken cancellationToken = default);

	Task<TResult> ExecuteAsync<TResult>(
		Func<CancellationToken, Task<TResult>> operation,
		CancellationToken cancellationToken = default);
}
