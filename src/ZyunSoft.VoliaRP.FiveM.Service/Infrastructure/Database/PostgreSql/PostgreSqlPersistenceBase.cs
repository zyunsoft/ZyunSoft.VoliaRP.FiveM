using Dapper;

using Npgsql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

/// <summary>
/// Надає persistence-класам спільні методи роботи з PostgreSQL-з'єднанням і поточною транзакцією.
/// </summary>
internal abstract class PostgreSqlPersistenceBase(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction? transaction = null)
{
	/// <summary>Спільна одиниця роботи для дочірніх класів persistence.</summary>
	protected PostgreSqlTransaction UnitOfWork => transaction
		?? throw new InvalidOperationException("Для цієї операції потрібна PostgreSQL-одиниця роботи.");

	/// <summary>Виконує запит і повертає всі рядки результату.</summary>
	protected async Task<IReadOnlyList<TResult>> QueryManyAsync<TResult>(
		string sql,
		object? parameters = null,
		CancellationToken cancellationToken = default)
	{
		if (transaction?.Connection is { } transactionConnection)
		{
			return [.. await transactionConnection.QueryAsync<TResult>(new CommandDefinition(
				sql,
				parameters,
				transaction.Transaction,
				cancellationToken: cancellationToken))];
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return [.. await connection.QueryAsync<TResult>(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken))];
	}

	/// <summary>Виконує запит і повертає один рядок або значення за замовчуванням.</summary>
	protected async Task<TResult?> QuerySingleOrDefaultAsync<TResult>(
		string sql,
		object? parameters = null,
		CancellationToken cancellationToken = default)
	{
		if (transaction?.Connection is { } transactionConnection)
		{
			return await transactionConnection.QuerySingleOrDefaultAsync<TResult>(new CommandDefinition(
				sql,
				parameters,
				transaction.Transaction,
				cancellationToken: cancellationToken));
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QuerySingleOrDefaultAsync<TResult>(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken));
	}

	/// <summary>Виконує запит, який має повернути рівно один рядок.</summary>
	protected async Task<TResult> QuerySingleAsync<TResult>(
		string sql,
		object? parameters = null,
		CancellationToken cancellationToken = default)
	{
		if (transaction?.Connection is { } transactionConnection)
		{
			return await transactionConnection.QuerySingleAsync<TResult>(new CommandDefinition(
				sql,
				parameters,
				transaction.Transaction,
				cancellationToken: cancellationToken));
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QuerySingleAsync<TResult>(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken));
	}

	/// <summary>Виконує SQL-команду в межах поточної транзакції або окремого короткого з'єднання.</summary>
	protected async Task<int> ExecuteAsync(
		string sql,
		object? parameters = null,
		CancellationToken cancellationToken = default)
	{
		if (transaction?.Connection is { } transactionConnection)
		{
			return await transactionConnection.ExecuteAsync(new CommandDefinition(
				sql,
				parameters,
				transaction.Transaction,
				cancellationToken: cancellationToken));
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.ExecuteAsync(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken));
	}

	/// <summary>Зберігає один запис атомарно в межах поточної одиниці роботи.</summary>
	protected Task ExecuteCommandAsync(
		string sql,
		object? parameters = null,
		CancellationToken cancellationToken = default)
	{
		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			_ = await connection.ExecuteAsync(new CommandDefinition(
				sql,
				parameters,
				databaseTransaction,
				cancellationToken: transactionCancellationToken));
		}, cancellationToken);
	}

	/// <summary>Виконує кілька команд атомарно через спільний механізм одиниці роботи.</summary>
	protected Task<TResult> ExecuteInTransactionAsync<TResult>(
		Func<NpgsqlConnection, NpgsqlTransaction, CancellationToken, Task<TResult>> operation,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);
		if (transaction is null)
		{
			return ExecuteInNewTransactionAsync(operation, cancellationToken);
		}

		return transaction.ExecuteAsync(async transactionCancellationToken =>
		{
			NpgsqlConnection connection = transaction.Connection
				?? throw new InvalidOperationException("Операція persistence має виконуватися в PostgreSQL-транзакції.");
			NpgsqlTransaction databaseTransaction = transaction.Transaction
				?? throw new InvalidOperationException("Операція persistence має виконуватися в PostgreSQL-транзакції.");

			return await operation(connection, databaseTransaction, transactionCancellationToken);
		}, cancellationToken);
	}

	/// <summary>Виконує кілька команд атомарно через спільний механізм одиниці роботи.</summary>
	protected Task ExecuteInTransactionAsync(
		Func<NpgsqlConnection, NpgsqlTransaction, CancellationToken, Task> operation,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);
		return ExecuteInTransactionAsync(
			async (connection, databaseTransaction, transactionCancellationToken) =>
			{
				await operation(connection, databaseTransaction, transactionCancellationToken);
				return true;
			},
			cancellationToken);
	}

	private async Task<TResult> ExecuteInNewTransactionAsync<TResult>(
		Func<NpgsqlConnection, NpgsqlTransaction, CancellationToken, Task<TResult>> operation,
		CancellationToken cancellationToken)
	{
		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		await using NpgsqlTransaction databaseTransaction = await connection.BeginTransactionAsync(cancellationToken);
		try
		{
			TResult result = await operation(connection, databaseTransaction, cancellationToken);
			await databaseTransaction.CommitAsync(cancellationToken);
			return result;
		}
		catch
		{
			await databaseTransaction.RollbackAsync(CancellationToken.None);
			throw;
		}
	}
}
