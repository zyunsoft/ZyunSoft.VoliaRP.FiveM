using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.ResolveUser;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence;

/// <summary>
/// PostgreSQL persistence для користувачів.
/// </summary>
internal sealed class UserPersistence(
	NpgsqlDataSource dataSource,
	UserCache userCache,
	PostgreSqlTransaction postgreSqlTransaction) : UserRepository
{
	private const string SelectFields = """
		id AS Id,
		fivem AS FiveM,
		license AS License,
		discord AS Discord,
		created_at AS CreatedAt,
		updated_at AS UpdatedAt
		""";

	private const string SelectByIdSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE id = @Id;
		""";

	private const string SelectByLicenseSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE license = @License;
		""";

	private const string SelectByAnyIdentifierSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE (@FiveM IS NOT NULL AND fivem = @FiveM)
			OR (@License IS NOT NULL AND license = @License)
			OR (@Discord IS NOT NULL AND discord = @Discord);
		""";

	private const string SelectByAllIdentifiersSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE fivem = @FiveM
			AND license = @License
			AND discord = @Discord;
		""";

	private const string InsertSql = """
		INSERT INTO users (
			fivem,
			license,
			discord,
			created_at,
			updated_at
		)
		VALUES (
			@FiveM,
			@License,
			@Discord,
			@CreatedAt,
			@UpdatedAt
		)
		ON CONFLICT DO NOTHING
		RETURNING id;
		""";

	private const string UpdateSql = """
		UPDATE users
		SET
			fivem = @FiveM,
			license = @License,
			discord = @Discord,
			updated_at = @UpdatedAt
		WHERE id = @Id
		RETURNING id;
		""";

	private const string DeleteSql = """
		DELETE FROM users
		WHERE id = @Id;
		""";

	public override async Task<User?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(id);

		UserModel? cachedModel = await userCache.FindByIdAsync(id.Value, cancellationToken);
		return cachedModel is not null
			? cachedModel.ToDomain()
			: await FindBySqlAsync(SelectByIdSql, new { Id = id.Value }, cancellationToken);
	}

	public override async Task<User?> FindByLicenseAsync(
		string license,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(license);

		return await FindBySqlAsync(
			SelectByLicenseSql,
			new { License = license },
			cancellationToken);
	}

	public override async Task<IReadOnlyList<User>> FindByAnyIdentifierAsync(
		ResolveUserConnectionIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		return await FindManyBySqlAsync(
			SelectByAnyIdentifierSql,
			new
			{
				identifiers.FiveM,
				identifiers.License,
				identifiers.Discord
			},
			cancellationToken);
	}

	public override async Task<UserId> SaveAsync(
		UserData data,
		UserId? id = null,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(data);

		return await postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(data, id, transactionCancellationToken),
			cancellationToken);
	}

	public override async Task DeleteAsync(
		UserId id,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(id);

		_ = await postgreSqlTransaction.ExecuteAsync(async transactionCancellationToken =>
		{
			NpgsqlConnection connection = postgreSqlTransaction.Connection
				?? throw new InvalidOperationException("Видалення користувача має виконуватися в PostgreSQL-транзакції.");

			_ = await connection.ExecuteAsync(new CommandDefinition(
				DeleteSql,
				new { Id = id.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: transactionCancellationToken));

			postgreSqlTransaction.RegisterPostCommit(() => userCache.RemoveByIdAsync(id.Value, CancellationToken.None));
			return true;
		}, cancellationToken);
	}

	private async Task<UserId> SaveInTransactionAsync(
		UserData data,
		UserId? id,
		CancellationToken cancellationToken)
	{
		UserDataModel model = UserDataModel.FromDomain(data);
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження користувача має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження користувача має виконуватися в PostgreSQL-транзакції.");

		var parameters = new
		{
			model.FiveM,
			model.License,
			model.Discord,
			model.CreatedAt,
			model.UpdatedAt
		};

		UserModel savedModel;
		try
		{
			if (id is null)
			{
				var insertedId = await connection.QuerySingleOrDefaultAsync<long?>(new CommandDefinition(
					InsertSql,
					parameters,
					transaction,
					cancellationToken: cancellationToken));

				savedModel = insertedId is not null
					? UserModel.FromDomain(data, insertedId.Value)
					: await connection.QuerySingleOrDefaultAsync<UserModel>(new CommandDefinition(
						SelectByAllIdentifiersSql,
						new
						{
							parameters.FiveM,
							parameters.License,
							parameters.Discord
						},
						transaction,
						cancellationToken: cancellationToken))
						?? throw new UserIdentifierAlreadyAssignedException();
			}
			else
			{
				var savedId = await connection.QuerySingleAsync<long>(new CommandDefinition(
					UpdateSql,
					new
					{
						Id = id.Value,
						parameters.FiveM,
						parameters.License,
						parameters.Discord,
						parameters.UpdatedAt
					},
					transaction,
					cancellationToken: cancellationToken));
				savedModel = UserModel.FromDomain(data, savedId);
			}
		}
		catch (PostgresException exception) when (
			exception.SqlState == PostgresErrorCodes.UniqueViolation
			&& exception.ConstraintName is "ux_users_fivem" or "ux_users_license" or "ux_users_discord")
		{
			throw new UserIdentifierAlreadyAssignedException();
		}

		postgreSqlTransaction.RegisterPostCommit(() => userCache.StoreAsync(savedModel, CancellationToken.None));
		return new UserId(savedModel.Id);
	}

	private async Task<User?> FindBySqlAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		UserModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<UserModel>(new CommandDefinition(
				sql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<UserModel>(new CommandDefinition(
				sql,
				parameters,
				cancellationToken: cancellationToken));
		}

		if (model is null)
		{
			return null;
		}

		await userCache.StoreAsync(model, cancellationToken);
		return model.ToDomain();
	}

	private async Task<IReadOnlyList<User>> FindManyBySqlAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		IReadOnlyList<UserModel> models;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			models = [.. await transactionConnection.QueryAsync<UserModel>(new CommandDefinition(
				sql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken))];
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			models = [.. await connection.QueryAsync<UserModel>(new CommandDefinition(
				sql,
				parameters,
				cancellationToken: cancellationToken))];
		}

		foreach (UserModel model in models)
		{
			await userCache.StoreAsync(model, cancellationToken);
		}

		return [.. models.Select(static model => model.ToDomain())];
	}
}
