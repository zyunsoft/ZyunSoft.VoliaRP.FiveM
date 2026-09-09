using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

/// <summary>
/// Виконує операції в межах однієї PostgreSQL-транзакції.
/// </summary>
public sealed class PostgreSqlTransaction(
	NpgsqlDataSource dataSource,
	ILogger<PostgreSqlTransaction> logger) : IUnitOfWork
{
	private readonly AsyncLocal<TransactionState?> currentState = new();
	private static readonly Action<ILogger, Exception?> PostCommitActionFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(PostCommitActionFailed)),
		"Не вдалося виконати дію після успішного commit PostgreSQL-транзакції.");

	/// <summary>
	/// Поточне з'єднання транзакції або <see langword="null"/> поза транзакцією.
	/// </summary>
	public NpgsqlConnection? Connection => currentState.Value?.Connection;

	/// <summary>
	/// Поточна транзакція або <see langword="null"/> поза транзакцією.
	/// </summary>
	public NpgsqlTransaction? Transaction => currentState.Value?.Transaction;

	/// <summary>
	/// Виконує операцію та фіксує її зміни як одну транзакцію.
	/// </summary>
	public async Task<TResult> ExecuteAsync<TResult>(
		Func<CancellationToken, Task<TResult>> operation,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);
		if (currentState.Value is not null)
		{
			return await operation(cancellationToken);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		await using NpgsqlTransaction transaction = await connection.BeginTransactionAsync(cancellationToken);
		TransactionState state = new(connection, transaction);
		currentState.Value = state;
		TResult result;

		try
		{
			result = await operation(cancellationToken);
			await transaction.CommitAsync(cancellationToken);
		}
		catch
		{
			await transaction.RollbackAsync(CancellationToken.None);
			throw;
		}
		finally
		{
			currentState.Value = null;
		}

		foreach (Func<Task> action in state.PostCommitActions)
		{
			try
			{
				await action();
			}
			catch (Exception exception)
			{
				PostCommitActionFailed(logger, exception);
			}
		}

		return result;
	}

	public Task ExecuteAsync(
		Func<CancellationToken, Task> operation,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return ExecuteAsync(
			async transactionCancellationToken =>
			{
				await operation(transactionCancellationToken);
				return true;
			},
			cancellationToken);
	}

	/// <summary>
	/// Реєструє дію, яку буде виконано лише після успішного commit.
	/// </summary>
	public void RegisterPostCommit(Func<Task> action)
	{
		ArgumentNullException.ThrowIfNull(action);

		TransactionState state = currentState.Value
			?? throw new InvalidOperationException("Дію після commit можна реєструвати лише в PostgreSQL-транзакції.");
		state.PostCommitActions.Add(action);
	}

	private sealed class TransactionState(NpgsqlConnection connection, NpgsqlTransaction transaction)
	{
		internal NpgsqlConnection Connection { get; } = connection;
		internal NpgsqlTransaction Transaction { get; } = transaction;
		internal List<Func<Task>> PostCommitActions { get; } = [];
	}
}
