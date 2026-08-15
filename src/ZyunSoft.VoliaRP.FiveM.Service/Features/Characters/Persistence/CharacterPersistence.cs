using System.Text.Json;

using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

internal sealed class CharacterPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	JsonSerializerOptions jsonSerializerOptions,
	CharacterCache cache,
	CharacterOwnerCache ownerCache) : ICharacterRepository
{
	public async Task<Character?> FindByIdAsync(CharacterId id, CancellationToken cancellationToken = default)
	{
		if (id.Value <= 0)
		{
			throw new CharacterIdMustBePositiveException();
		}

		if (transaction.Connection is null)
		{
			CharacterCacheEntry? cached = await cache.FindByIdAsync(id, cancellationToken);
			if (cached is not null)
			{
				return cached.ToAggregate();
			}
		}

		const string sql = """
			SELECT id AS Id, user_id AS OwnerId, first_name AS FirstName,
			       birth_surname AS BirthSurname, current_surname AS CurrentSurname,
			       surname_origin AS SurnameOrigin, status AS Status,
			       model_id AS ModelId, model_gender AS ModelGender,
			       appearance::text AS Appearance, created_at AS CreatedAt, updated_at AS UpdatedAt
			FROM characters WHERE id = @Id;
			""";
		CharacterRow? row = await QuerySingleOrDefaultAsync(sql, new { Id = id.Value }, cancellationToken);
		Character? character = row?.ToAggregate(jsonSerializerOptions);
		if (character is not null && transaction.Connection is null)
		{
			await cache.StoreAsync(character, cancellationToken);
		}

		return character;
	}

	public async Task<IReadOnlyList<Character>> FindByOwnerIdAsync(UserId ownerId, CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterOwnerIdRequiredException();
		}

		if (transaction.Connection is null)
		{
			CharacterOwnerCacheEntry? cached = await ownerCache.FindAsync(ownerId, cancellationToken);
			if (cached is not null)
			{
				return cached.ToAggregates();
			}
		}

		const string sql = """
			SELECT id AS Id, user_id AS OwnerId, first_name AS FirstName,
			       birth_surname AS BirthSurname, current_surname AS CurrentSurname,
			       surname_origin AS SurnameOrigin, status AS Status,
			       model_id AS ModelId, model_gender AS ModelGender,
			       appearance::text AS Appearance, created_at AS CreatedAt, updated_at AS UpdatedAt
			FROM characters WHERE user_id = @OwnerId ORDER BY id;
			""";
		IReadOnlyList<Character> result = [.. (await QueryAsync(sql, new { OwnerId = ownerId.Value }, cancellationToken)).Select(row => row.ToAggregate(jsonSerializerOptions))];
		if (transaction.Connection is null)
		{
			await ownerCache.StoreAsync(ownerId, result, cancellationToken);
		}

		return result;
	}

	public Task<Character> SaveAsync(CharacterData data, CancellationToken cancellationToken = default)
	{
		if (data is null)
		{
			throw new CharacterDataRequiredException();
		}

		return SaveAsync(Character.Create(data), cancellationToken);
	}

	public Task<Character> SaveAsync(CharacterId id, CharacterData data, CancellationToken cancellationToken = default)
	{
		if (data is null)
		{
			throw new CharacterDataRequiredException();
		}

		return SaveAsync(Character.Restore(id, data), cancellationToken);
	}

	public async Task<Character> SaveAsync(Character character, CancellationToken cancellationToken = default)
	{
		if (character is null)
		{
			throw new CharacterRequiredException();
		}

		return await transaction.ExecuteAsync(async token =>
		{
			Character saved = await SaveCoreAsync(character, token);
			transaction.RegisterPostCommit(async () =>
			{
				await cache.StoreAsync(saved);
				await ownerCache.RemoveAsync(saved.Data.OwnerId);
			});
			return saved;
		}, cancellationToken);
	}

	private async Task<Character> SaveCoreAsync(Character character, CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = transaction.Connection ?? throw new InvalidOperationException("Персонажа потрібно зберігати в PostgreSQL-транзакції.");
		var appearance = JsonSerializer.Serialize(character.Data.Appearance, jsonSerializerOptions);
		const string fields = """
			id AS Id, user_id AS OwnerId, first_name AS FirstName,
			birth_surname AS BirthSurname, current_surname AS CurrentSurname,
			surname_origin AS SurnameOrigin, status AS Status,
			model_id AS ModelId, model_gender AS ModelGender,
			appearance::text AS Appearance, created_at AS CreatedAt, updated_at AS UpdatedAt
			""";
		if (character.Id.Value > 0)
		{
			var updateSql = $"""
				UPDATE characters SET user_id=@OwnerId, first_name=@FirstName, birth_surname=@BirthSurname,
				 current_surname=@CurrentSurname, surname_origin=@SurnameOrigin, status=@Status,
				 model_id=@ModelId, model_gender=@ModelGender, appearance=CAST(@Appearance AS jsonb), updated_at=CURRENT_TIMESTAMP
				WHERE id=@Id AND user_id=@OwnerId RETURNING {fields};
				""";
			CharacterRow? row = await connection.QuerySingleOrDefaultAsync<CharacterRow>(new CommandDefinition(updateSql, Parameters(character, appearance), transaction.Transaction, cancellationToken: cancellationToken)) ?? throw new CharacterForSaveNotFoundException();
			return row.ToAggregate(jsonSerializerOptions);
		}

		var insertSql = $"""
			INSERT INTO characters (user_id, first_name, birth_surname, current_surname, surname_origin, status, model_id, model_gender, appearance)
			VALUES (@OwnerId, @FirstName, @BirthSurname, @CurrentSurname, @SurnameOrigin, @Status, @ModelId, @ModelGender, CAST(@Appearance AS jsonb))
			RETURNING {fields};
			""";
		CharacterRow inserted = await connection.QuerySingleAsync<CharacterRow>(new CommandDefinition(insertSql, Parameters(character, appearance), transaction.Transaction, cancellationToken: cancellationToken));
		return inserted.ToAggregate(jsonSerializerOptions);
	}

	private static object Parameters(Character character, string appearance)
	{
		return new
		{
			Id = character.Id.Value,
			OwnerId = character.Data.OwnerId.Value,
			FirstName = character.Data.Name.FirstName.Value,
			BirthSurname = character.Data.Name.BirthSurname.Value,
			CurrentSurname = character.Data.Name.CurrentSurname.Value,
			SurnameOrigin = (short)character.Data.Name.SurnameOrigin,
			Status = (short)character.Data.Status,
			ModelId = character.Data.Model.Id.Value,
			ModelGender = (short)character.Data.Model.Gender,
			Appearance = appearance
		};
	}

	private async Task<CharacterRow?> QuerySingleOrDefaultAsync(string sql, object parameters, CancellationToken cancellationToken)
	{
		CommandDefinition command = new(sql, parameters, transaction.Transaction, cancellationToken: cancellationToken);
		if (transaction.Connection is not null)
		{
			return await transaction.Connection.QuerySingleOrDefaultAsync<CharacterRow>(command);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QuerySingleOrDefaultAsync<CharacterRow>(command);
	}

	private async Task<IEnumerable<CharacterRow>> QueryAsync(string sql, object parameters, CancellationToken cancellationToken)
	{
		CommandDefinition command = new(sql, parameters, transaction.Transaction, cancellationToken: cancellationToken);
		if (transaction.Connection is not null)
		{
			return await transaction.Connection.QueryAsync<CharacterRow>(command);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QueryAsync<CharacterRow>(command);
	}

	private sealed class CharacterRow
	{
		public required long Id { get; init; }
		public required long OwnerId { get; init; }
		public required string FirstName { get; init; }
		public required string BirthSurname { get; init; }
		public required string CurrentSurname { get; init; }
		public required short SurnameOrigin { get; init; }
		public required short Status { get; init; }
		public required string ModelId { get; init; }
		public required short ModelGender { get; init; }
		public required string Appearance { get; init; }
		public required DateTimeOffset CreatedAt { get; init; }
		public required DateTimeOffset UpdatedAt { get; init; }

		public Character ToAggregate(JsonSerializerOptions options)
		{
			CharacterAppearance appearance = JsonSerializer.Deserialize<CharacterAppearance>(Appearance, options) ?? throw new CharacterAppearanceRequiredException();
			return Character.Restore(new CharacterId(Id), new CharacterData(new UserId(OwnerId), new CharacterName(new CharacterFirstName(FirstName), new CharacterSurname(BirthSurname), new CharacterSurname(CurrentSurname), (CharacterSurnameOrigin)SurnameOrigin), (CharacterStatus)Status, CharacterModel.Create(new CharacterModelId(ModelId), (CharacterModelGender)ModelGender), appearance));
		}
	}
}
