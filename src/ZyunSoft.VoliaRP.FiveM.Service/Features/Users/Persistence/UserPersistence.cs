using System.Text.Json;

using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

/// <summary>
/// PostgreSQL persistence для користувачів.
/// </summary>
internal sealed class UserPersistence(
	NpgsqlDataSource dataSource,
	UserCache userCache,
	PostgreSqlTransaction postgreSqlTransaction,
	JsonSerializerOptions serializerOptions) : UserRepository
{
	private const string SelectFields = """
		id AS Id,
		fivem AS FiveM,
		license AS License,
		discord AS Discord,
		state::text AS StateJson,
		state_revision AS StateRevision,
		created_at AS CreatedAt,
		updated_at AS UpdatedAt
		""";

	private const string SelectByIdSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE id = @Id;
		""";

	private const string SelectByIdentifiersSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE fivem = @FiveM
			AND license = @License
			AND discord = @Discord;
		""";

	private const string SelectByAnyIdentifierSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE fivem = @FiveM
			OR license = @License
			OR discord = @Discord
		LIMIT 1;
		""";

	private const string InsertSql = """
		INSERT INTO users (
			fivem,
			license,
			discord,
			state,
			state_revision,
			created_at,
			updated_at
		)
		VALUES (
			@FiveM,
			@License,
			@Discord,
			CAST(@StateJson AS jsonb),
			@StateRevision,
			@CreatedAt,
			@UpdatedAt
		)
		ON CONFLICT (fivem, license, discord) DO UPDATE SET
			state = EXCLUDED.state,
			state_revision = EXCLUDED.state_revision,
			updated_at = EXCLUDED.updated_at
		RETURNING id;
		""";

	private const string UpdateSql = """
		UPDATE users
		SET
			fivem = @FiveM,
			license = @License,
			discord = @Discord,
			state = CAST(@StateJson AS jsonb),
			state_revision = @StateRevision,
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
			? UserMapper.ToDomain(cachedModel)
			: await FindBySqlAsync(SelectByIdSql, new { Id = id.Value }, cancellationToken);
	}

	public override async Task<User?> FindByIdentifiersAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		UserModel? cachedModel = await userCache.FindByIdentifiersAsync(identifiers, cancellationToken);
		return cachedModel is not null
			? UserMapper.ToDomain(cachedModel)
			: await FindBySqlAsync(
				SelectByIdentifiersSql,
				new
				{
					identifiers.FiveM,
					identifiers.License,
					identifiers.Discord
				},
				cancellationToken);
	}

	public override async Task<User?> FindByAnyIdentifierAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		UserModel? cachedModel = await userCache.FindByAnyIdentifierAsync(identifiers, cancellationToken);
		return cachedModel is not null
			? UserMapper.ToDomain(cachedModel)
			: await FindBySqlAsync(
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
		UserDataModel model = UserMapper.ToDataModel(data, serializerOptions);
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження користувача має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження користувача має виконуватися в PostgreSQL-транзакції.");

		var parameters = new
		{
			model.FiveM,
			model.License,
			model.Discord,
			model.StateJson,
			model.StateRevision,
			model.CreatedAt,
			model.UpdatedAt
		};

		long savedId;
		try
		{
			savedId = id is null
				? await connection.QuerySingleAsync<long>(new CommandDefinition(
					InsertSql,
					parameters,
					transaction,
					cancellationToken: cancellationToken))
				: await connection.QuerySingleAsync<long>(new CommandDefinition(
					UpdateSql,
					new
					{
						Id = id.Value,
						parameters.FiveM,
						parameters.License,
						parameters.Discord,
						parameters.StateJson,
						parameters.StateRevision,
						parameters.UpdatedAt
					},
					transaction,
					cancellationToken: cancellationToken));
		}
		catch (PostgresException exception) when (
			exception.SqlState == PostgresErrorCodes.UniqueViolation
			&& exception.ConstraintName is "ux_users_fivem" or "ux_users_license" or "ux_users_discord")
		{
			throw new UserIdentifierAlreadyAssignedException();
		}

		UserModel savedModel = UserMapper.ToModel(model, savedId);
		postgreSqlTransaction.RegisterPostCommit(() => userCache.StoreAsync(savedModel, CancellationToken.None));
		return new UserId(savedId);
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
		return UserMapper.ToDomain(model);
	}
}
