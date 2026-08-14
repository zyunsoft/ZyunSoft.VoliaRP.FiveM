using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

/// <summary>
/// PostgreSQL persistence локальних користувачів Service.
/// </summary>
internal sealed class UserPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	UserCache cache) : IUserRepository
{
	public async Task<User?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default)
	{
		if (id.Value <= 0)
		{
			throw new UserIdRequiredException();
		}

		if (transaction.Connection is null)
		{
			UserCacheEntry? cached = await cache.FindByIdAsync(id, cancellationToken);
			if (cached is not null)
			{
				return cached.ToAggregate();
			}
		}

		const string sql = """
			SELECT
				id AS Id,
				identity_user_id AS IdentityUserId,
				social_club_id AS SocialClubId,
				discord_id AS DiscordId,
				created_at AS CreatedAt,
				updated_at AS UpdatedAt
			FROM users
			WHERE id = @Id;
			""";

		CommandDefinition command = new(
			sql,
			new { Id = id.Value },
			transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			UserRow? row = await transaction.Connection.QuerySingleOrDefaultAsync<UserRow>(command);
			return row?.ToAggregate();
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		UserRow? persistedRow = await connection.QuerySingleOrDefaultAsync<UserRow>(command);
		User? user = persistedRow?.ToAggregate();
		if (user is not null)
		{
			await cache.StoreAsync(user, cancellationToken);
		}

		return user;
	}

	public async Task<User?> FindByIdentityUserIdAsync(
		IdentityUserId identityUserId,
		CancellationToken cancellationToken = default)
	{
		if (transaction.Connection is null)
		{
			UserCacheEntry? cached = await cache.FindByIdentityUserIdAsync(identityUserId, cancellationToken);
			if (cached is not null)
			{
				return cached.ToAggregate();
			}
		}

		const string sql = """
			SELECT
				id AS Id,
				identity_user_id AS IdentityUserId,
				social_club_id AS SocialClubId,
				discord_id AS DiscordId,
				created_at AS CreatedAt,
				updated_at AS UpdatedAt
			FROM users
			WHERE identity_user_id = @IdentityUserId;
			""";

		CommandDefinition command = new(
			sql,
			new { IdentityUserId = identityUserId.Value },
			transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			UserRow? row = await transaction.Connection.QuerySingleOrDefaultAsync<UserRow>(command);
			return row?.ToAggregate();
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		UserRow? persistedRow = await connection.QuerySingleOrDefaultAsync<UserRow>(command);
		User? user = persistedRow?.ToAggregate();
		if (user is not null)
		{
			await cache.StoreAsync(user, cancellationToken);
		}

		return user;
	}

	public async Task<User?> FindBySocialClubIdAsync(
		SocialClubId socialClubId,
		CancellationToken cancellationToken = default)
	{
		if (transaction.Connection is null)
		{
			UserCacheEntry? cached = await cache.FindBySocialClubIdAsync(socialClubId, cancellationToken);
			if (cached is not null)
			{
				return cached.ToAggregate();
			}
		}

		const string sql = """
			SELECT
				id AS Id,
				identity_user_id AS IdentityUserId,
				social_club_id AS SocialClubId,
				discord_id AS DiscordId,
				created_at AS CreatedAt,
				updated_at AS UpdatedAt
			FROM users
			WHERE social_club_id = @SocialClubId;
			""";

		CommandDefinition command = new(
			sql,
			new { SocialClubId = socialClubId.Value },
			transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			UserRow? row = await transaction.Connection.QuerySingleOrDefaultAsync<UserRow>(command);
			return row?.ToAggregate();
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		UserRow? persistedRow = await connection.QuerySingleOrDefaultAsync<UserRow>(command);
		User? user = persistedRow?.ToAggregate();
		if (user is not null)
		{
			await cache.StoreAsync(user, cancellationToken);
		}

		return user;
	}

	public async Task<User?> FindByDiscordIdAsync(
		DiscordId discordId,
		CancellationToken cancellationToken = default)
	{
		if (transaction.Connection is null)
		{
			UserCacheEntry? cached = await cache.FindByDiscordIdAsync(discordId, cancellationToken);
			if (cached is not null)
			{
				return cached.ToAggregate();
			}
		}

		const string sql = """
			SELECT
				id AS Id,
				identity_user_id AS IdentityUserId,
				social_club_id AS SocialClubId,
				discord_id AS DiscordId,
				created_at AS CreatedAt,
				updated_at AS UpdatedAt
			FROM users
			WHERE discord_id = @DiscordId;
			""";

		CommandDefinition command = new(
			sql,
			new { DiscordId = discordId.Value },
			transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			UserRow? row = await transaction.Connection.QuerySingleOrDefaultAsync<UserRow>(command);
			return row?.ToAggregate();
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		UserRow? persistedRow = await connection.QuerySingleOrDefaultAsync<UserRow>(command);
		User? user = persistedRow?.ToAggregate();
		if (user is not null)
		{
			await cache.StoreAsync(user, cancellationToken);
		}

		return user;
	}

	public Task<User> SaveAsync(
		UserData data,
		CancellationToken cancellationToken = default)
	{
		if (data is null)
		{
			throw new UserDataRequiredException();
		}

		return SaveAsync(new UserId(0), data, cancellationToken);
	}

	public async Task<User> SaveAsync(
		UserId id,
		UserData data,
		CancellationToken cancellationToken = default)
	{
		if (data is null)
		{
			throw new UserDataRequiredException();
		}

		User user = User.Restore(
			id,
			data);

		return await SaveAsync(user, cancellationToken);
	}

	public async Task<User> SaveAsync(
		User user,
		CancellationToken cancellationToken = default)
	{
		if (user is null)
		{
			throw new UserRequiredException();
		}

		return await transaction.ExecuteAsync(
			operation: async token =>
			{
				User savedUser = await SaveCoreAsync(user, token);
				transaction.RegisterPostCommit(() => cache.StoreAsync(savedUser));
				return savedUser;
			},
			cancellationToken);
	}

	private async Task<User> SaveCoreAsync(
		User user,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = transaction.Connection
			?? throw new InvalidOperationException("Збереження користувача має виконуватися в PostgreSQL-транзакції.");

		// Серіалізуємо Save для одного identity_user_id між паралельними запитами.
		const string lockSql = """
			SELECT pg_advisory_xact_lock(
				hashtextextended(CAST(@IdentityUserId AS text), 0));
			""";

		_ = await connection.ExecuteAsync(new CommandDefinition(
			lockSql,
			new { IdentityUserId = user.Data.IdentityUserId.Value },
			transaction.Transaction,
			cancellationToken: cancellationToken));

		await EnsureIdentifierAvailableAsync(
			connection,
			"social_club_id",
			user.Data.SocialClubId?.Value,
			user.Data.IdentityUserId,
			cancellationToken);
		await EnsureIdentifierAvailableAsync(
			connection,
			"discord_id",
			user.Data.DiscordId.Value,
			user.Data.IdentityUserId,
			cancellationToken);

		var selectExistingSql = user.Id.Value > 0
			? """
				SELECT
					id AS Id,
					identity_user_id AS IdentityUserId,
					social_club_id AS SocialClubId,
					discord_id AS DiscordId,
					created_at AS CreatedAt,
					updated_at AS UpdatedAt
				FROM users
				WHERE id = @Id AND identity_user_id = @IdentityUserId;
				"""
			: """
				SELECT
					id AS Id,
					identity_user_id AS IdentityUserId,
					social_club_id AS SocialClubId,
					discord_id AS DiscordId,
					created_at AS CreatedAt,
					updated_at AS UpdatedAt
				FROM users
				WHERE identity_user_id = @IdentityUserId;
				""";

		UserRow? existingRow = await connection.QuerySingleOrDefaultAsync<UserRow>(new CommandDefinition(
			selectExistingSql,
			new
			{
				Id = user.Id.Value,
				IdentityUserId = user.Data.IdentityUserId.Value
			},
			transaction.Transaction,
			cancellationToken: cancellationToken));

		if (existingRow is not null)
		{
			User existingUser = existingRow.ToAggregate();
			User mergedUser = existingUser.MergeData(user.Data);
			if (mergedUser.HasSameData(existingUser.Data))
			{
				return existingUser;
			}

			const string updateSql = """
				UPDATE users
				SET social_club_id = @SocialClubId,
					discord_id = @DiscordId,
					updated_at = CURRENT_TIMESTAMP
				WHERE id = @Id
				RETURNING
					id AS Id,
					identity_user_id AS IdentityUserId,
					social_club_id AS SocialClubId,
					discord_id AS DiscordId,
					created_at AS CreatedAt,
					updated_at AS UpdatedAt;
				""";

			UserRow updatedRow = await connection.QuerySingleAsync<UserRow>(new CommandDefinition(
				updateSql,
				new
				{
					Id = mergedUser.Id.Value,
					SocialClubId = mergedUser.Data.SocialClubId?.Value,
					DiscordId = mergedUser.Data.DiscordId.Value
				},
				transaction.Transaction,
				cancellationToken: cancellationToken));

			return updatedRow.ToAggregate();
		}

		if (user.Id.Value > 0)
		{
			throw new UserForSaveNotFoundException();
		}

		const string insertSql = """
			INSERT INTO users (
				identity_user_id,
				social_club_id,
				discord_id
			)
			VALUES (
				@IdentityUserId,
				@SocialClubId,
				@DiscordId
			)
			RETURNING
				id AS Id,
				identity_user_id AS IdentityUserId,
				social_club_id AS SocialClubId,
				discord_id AS DiscordId,
				created_at AS CreatedAt,
				updated_at AS UpdatedAt;
			""";

		UserRow insertedRow = await connection.QuerySingleAsync<UserRow>(new CommandDefinition(
			insertSql,
			new
			{
				IdentityUserId = user.Data.IdentityUserId.Value,
				SocialClubId = user.Data.SocialClubId?.Value,
				DiscordId = user.Data.DiscordId.Value
			},
			transaction.Transaction,
			cancellationToken: cancellationToken));

		return insertedRow.ToAggregate();
	}

	private async Task EnsureIdentifierAvailableAsync(
		NpgsqlConnection connection,
		string columnName,
		string? identifier,
		IdentityUserId identityUserId,
		CancellationToken cancellationToken)
	{
		if (string.IsNullOrWhiteSpace(identifier))
		{
			return;
		}

		const string lockSql = """
			SELECT pg_advisory_xact_lock(
				hashtextextended(CONCAT(@ColumnName, ':', @Identifier), 0));
			""";

		_ = await connection.ExecuteAsync(new CommandDefinition(
			lockSql,
			new { ColumnName = columnName, Identifier = identifier.Trim() },
			transaction.Transaction,
			cancellationToken: cancellationToken));

		var ownerSql = columnName switch
		{
			"social_club_id" => "SELECT identity_user_id FROM users WHERE social_club_id = @Identifier;",
			"discord_id" => "SELECT identity_user_id FROM users WHERE discord_id = @Identifier;",
			_ => throw new InvalidOperationException("Непідтримуваний ідентифікатор користувача.")
		};

		Guid? ownerIdentityUserId = await connection.QuerySingleOrDefaultAsync<Guid?>(new CommandDefinition(
			ownerSql,
			new { Identifier = identifier.Trim() },
			transaction.Transaction,
			cancellationToken: cancellationToken));
		if (ownerIdentityUserId is null || ownerIdentityUserId == identityUserId.Value)
		{
			return;
		}

		if (columnName == "social_club_id")
		{
			throw new UserSocialClubIdAlreadyAssignedException();
		}

		throw new UserDiscordIdAlreadyAssignedException();
	}

	private sealed class UserRow
	{
		public required long Id { get; init; }
		public required Guid IdentityUserId { get; init; }
		public string? SocialClubId { get; init; }
		public required string DiscordId { get; init; }
		public required DateTimeOffset CreatedAt { get; init; }
		public required DateTimeOffset UpdatedAt { get; init; }

		public User ToAggregate()
		{
			return User.Restore(
				new UserId(Id),
				new UserData(
					new IdentityUserId(IdentityUserId),
					SocialClubId is null ? null : new SocialClubId(SocialClubId),
					new DiscordId(DiscordId)));
		}
	}
}
