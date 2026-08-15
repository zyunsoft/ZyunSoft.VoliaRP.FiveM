using System.Text.Json;

using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts.Persistence;

internal sealed class CharacterDraftPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	JsonSerializerOptions jsonSerializerOptions,
	CharacterDraftCache cache) : ICharacterDraftRepository
{
	public async Task<CharacterDraft?> FindByIdAsync(CharacterDraftId id, CancellationToken cancellationToken = default)
	{
		if (id.Value <= 0)
		{
			throw new CharacterDraftIdMustBePositiveException();
		}

		if (transaction.Connection is null)
		{
			CharacterDraftCacheEntry? cached = await cache.FindByIdAsync(id, cancellationToken);
			if (cached is not null)
			{
				if (cached.ExpiresAt > DateTimeOffset.UtcNow)
				{
					return cached.ToAggregate();
				}

				_ = await cache.RemoveAsync(cached.Id, cancellationToken);
			}
		}

		CharacterDraftRow? row = await QuerySingleOrDefaultAsync(BaseSelect + " WHERE id = @Id AND expires_at > CURRENT_TIMESTAMP;", new { Id = id.Value }, cancellationToken);
		CharacterDraft? draft = row?.ToAggregate(jsonSerializerOptions);
		if (draft is not null && transaction.Connection is null)
		{
			await cache.StoreAsync(draft, cancellationToken);
		}

		return draft;
	}

	public async Task<CharacterDraft?> FindActiveAsync(UserId ownerId, CharacterId? characterId, CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		if (transaction.Connection is null)
		{
			CharacterDraftCacheEntry? cached = await cache.FindActiveAsync(ownerId, characterId, cancellationToken);
			if (cached is not null)
			{
				if (cached.ExpiresAt > DateTimeOffset.UtcNow)
				{
					return cached.ToAggregate();
				}

				_ = await cache.RemoveAsync(cached.Id, cancellationToken);
			}
		}

		var sql = BaseSelect + " WHERE user_id = @OwnerId AND expires_at > CURRENT_TIMESTAMP AND ((@CharacterId IS NULL AND character_id IS NULL) OR character_id = @CharacterId) ORDER BY id DESC LIMIT 1;";
		CharacterDraftRow? row = await QuerySingleOrDefaultAsync(sql, new { OwnerId = ownerId.Value, CharacterId = characterId?.Value }, cancellationToken);
		CharacterDraft? draft = row?.ToAggregate(jsonSerializerOptions);
		if (draft is not null && transaction.Connection is null)
		{
			await cache.StoreAsync(draft, cancellationToken);
		}

		return draft;
	}

	public async Task<CharacterDraft> SaveAsync(CharacterDraft draft, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(draft);
		return await transaction.ExecuteAsync(async token =>
		{
			CharacterDraft saved = await SaveCoreAsync(draft, token);
			transaction.RegisterPostCommit(() => cache.StoreAsync(saved));
			return saved;
		}, cancellationToken);
	}

	public async Task<bool> RemoveAsync(CharacterDraftId id, int expectedVersion, CancellationToken cancellationToken = default)
	{
		if (id.Value <= 0)
		{
			throw new CharacterDraftIdMustBePositiveException();
		}

		if (expectedVersion <= 0)
		{
			throw new CharacterDraftVersionInvalidException();
		}

		return await transaction.ExecuteAsync(async token =>
		{
			NpgsqlConnection connection = transaction.Connection ?? throw new InvalidOperationException("Draft потрібно видаляти в PostgreSQL-транзакції.");
			var affected = await connection.ExecuteAsync(new CommandDefinition(
				"DELETE FROM character_drafts WHERE id = @Id AND version = @ExpectedVersion;",
				new { Id = id.Value, ExpectedVersion = expectedVersion },
				transaction.Transaction,
				cancellationToken: token));
			if (affected > 0)
			{
				transaction.RegisterPostCommit(() => cache.RemoveAsync(id));
			}

			return affected > 0;
		}, cancellationToken);
	}

	private async Task<CharacterDraft> SaveCoreAsync(CharacterDraft draft, CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = transaction.Connection ?? throw new InvalidOperationException("Draft потрібно зберігати в PostgreSQL-транзакції.");
		var data = JsonSerializer.Serialize(draft.Data, jsonSerializerOptions);
		if (draft.Id.Value > 0)
		{
			const string updateSql = """
				UPDATE character_drafts
				SET data = CAST(@Data AS jsonb), version = @NextVersion,
					updated_at = CURRENT_TIMESTAMP, expires_at = @ExpiresAt
				WHERE id = @Id AND version = @Version
				RETURNING id AS Id, user_id AS OwnerId, character_id AS CharacterId,
					data::text AS Data, version AS Version, created_at AS CreatedAt,
					updated_at AS UpdatedAt, expires_at AS ExpiresAt;
				""";
			CharacterDraftRow? row = await connection.QuerySingleOrDefaultAsync<CharacterDraftRow>(new CommandDefinition(updateSql, Parameters(draft, data, draft.Version + 1), transaction.Transaction, cancellationToken: cancellationToken)) ?? throw new CharacterDraftConcurrencyException();
			return row.ToAggregate(jsonSerializerOptions);
		}

		const string insertSql = """
			INSERT INTO character_drafts (user_id, character_id, data, version, expires_at)
			VALUES (@OwnerId, @CharacterId, CAST(@Data AS jsonb), 1, @ExpiresAt)
			ON CONFLICT (user_id) DO UPDATE
			SET character_id = EXCLUDED.character_id,
				data = EXCLUDED.data,
				version = character_drafts.version + 1,
				updated_at = CURRENT_TIMESTAMP,
				expires_at = EXCLUDED.expires_at
			RETURNING id AS Id, user_id AS OwnerId, character_id AS CharacterId, data::text AS Data, version AS Version, created_at AS CreatedAt, updated_at AS UpdatedAt, expires_at AS ExpiresAt;
			""";
		CharacterDraftRow inserted = await connection.QuerySingleAsync<CharacterDraftRow>(new CommandDefinition(insertSql, Parameters(draft, data, 1), transaction.Transaction, cancellationToken: cancellationToken));
		return inserted.ToAggregate(jsonSerializerOptions);
	}

	private static object Parameters(CharacterDraft draft, string data, int nextVersion)
	{
		return new
		{
			Id = draft.Id.Value,
			OwnerId = draft.OwnerId.Value,
			CharacterId = draft.CharacterId?.Value,
			Data = data,
			draft.Version,
			NextVersion = nextVersion,
			draft.ExpiresAt
		};
	}

	private async Task<CharacterDraftRow?> QuerySingleOrDefaultAsync(string sql, object parameters, CancellationToken cancellationToken)
	{
		CommandDefinition command = new(sql, parameters, transaction.Transaction, cancellationToken: cancellationToken);
		if (transaction.Connection is not null)
		{
			return await transaction.Connection.QuerySingleOrDefaultAsync<CharacterDraftRow>(command);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QuerySingleOrDefaultAsync<CharacterDraftRow>(command);
	}

	private const string BaseSelect = "SELECT id AS Id, user_id AS OwnerId, character_id AS CharacterId, data::text AS Data, version AS Version, created_at AS CreatedAt, updated_at AS UpdatedAt, expires_at AS ExpiresAt FROM character_drafts";

	private sealed class CharacterDraftRow
	{
		public required long Id { get; init; }
		public required long OwnerId { get; init; }
		public long? CharacterId { get; init; }
		public required string Data { get; init; }
		public required int Version { get; init; }
		public required DateTimeOffset CreatedAt { get; init; }
		public required DateTimeOffset UpdatedAt { get; init; }
		public required DateTimeOffset ExpiresAt { get; init; }

		public CharacterDraft ToAggregate(JsonSerializerOptions options)
		{
			CharacterData data = JsonSerializer.Deserialize<CharacterData>(Data, options) ?? throw new CharacterDataRequiredException();
			return CharacterDraft.Restore(new CharacterDraftId(Id), new UserId(OwnerId), CharacterId is null ? null : new CharacterId(CharacterId.Value), data, Version, CreatedAt, UpdatedAt, ExpiresAt);
		}
	}
}
