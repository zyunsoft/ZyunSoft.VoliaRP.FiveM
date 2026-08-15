using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

/// <summary>Кеш одного персонажа. Alias-ключі для персонажа не змішуються зі списком власника.</summary>
internal sealed class CharacterCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CharacterCacheEntry>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string ModelKeyPrefix = "characters:id:";

	public Task<CharacterCacheEntry?> FindByIdAsync(CharacterId id, CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	public Task StoreAsync(Character character, CancellationToken cancellationToken = default)
	{
		if (character is null)
		{
			throw new CharacterRequiredException();
		}

		return StoreAsync(ComposeIdKey(character.Id), new CharacterCacheEntry(character.Id, character.Data), [], cancellationToken: cancellationToken);
	}

	private string ComposeIdKey(CharacterId id)
	{
		return ComposeKey(ModelKeyPrefix) + id.Value.ToString(CultureInfo.InvariantCulture);
	}
}

internal sealed record CharacterCacheEntry(CharacterId Id, CharacterData Data)
{
	public Character ToAggregate()
	{
		return Character.Restore(Id, Data);
	}
}

/// <summary>Кеш списку персонажів власника з alias для пошуку за UserId.</summary>
internal sealed class CharacterOwnerCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CharacterOwnerCacheEntry>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	public Task<CharacterOwnerCacheEntry?> FindAsync(UserId ownerId, CancellationToken cancellationToken = default)
	{
		return GetByAliasAsync(ComposeOwnerAlias(ownerId), cancellationToken);
	}

	public Task StoreAsync(UserId ownerId, IReadOnlyList<Character> characters, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(characters);

		var key = ComposeOwnerKey(ownerId);
		return StoreAsync(key, new CharacterOwnerCacheEntry(ownerId, [.. characters.Select(static character => new CharacterCacheEntry(character.Id, character.Data))]), [ComposeOwnerAlias(ownerId)], cancellationToken: cancellationToken);
	}

	public Task RemoveAsync(UserId ownerId, CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeOwnerKey(ownerId), cancellationToken);
	}

	private string ComposeOwnerKey(UserId ownerId)
	{
		return ComposeKey($"characters:owner:{ownerId.Value}");
	}

	private string ComposeOwnerAlias(UserId ownerId)
	{
		return ComposeKey($"characters:user-id:{ownerId.Value}");
	}
}

internal sealed record CharacterOwnerCacheEntry(UserId OwnerId, IReadOnlyList<CharacterCacheEntry> Characters)
{
	public IReadOnlyList<Character> ToAggregates()
	{
		return [.. Characters.Select(static character => character.ToAggregate())];
	}
}
