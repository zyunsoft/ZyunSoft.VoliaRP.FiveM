using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts.Persistence;

internal sealed class CharacterDraftCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CharacterDraftCacheEntry>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "characters:drafts:id:";

	public Task<CharacterDraftCacheEntry?> FindByIdAsync(CharacterDraftId id, CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	public Task<CharacterDraftCacheEntry?> FindActiveAsync(UserId ownerId, CharacterId? characterId, CancellationToken cancellationToken = default)
	{
		return GetByAliasAsync(ComposeTargetAlias(ownerId, characterId), cancellationToken);
	}

	public Task StoreAsync(CharacterDraft draft, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(draft);
		TimeSpan timeToLive = draft.ExpiresAt - DateTimeOffset.UtcNow;
		if (timeToLive <= TimeSpan.Zero)
		{
			return Task.CompletedTask;
		}

		return StoreAsync(
			ComposeIdKey(draft.Id),
			CharacterDraftCacheEntry.FromAggregate(draft),
			[ComposeTargetAlias(draft.OwnerId, draft.CharacterId)],
			timeToLive,
			cancellationToken: cancellationToken);
	}

	public Task<bool> RemoveAsync(CharacterDraftId id, CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeIdKey(id), cancellationToken);
	}

	private string ComposeIdKey(CharacterDraftId id)
	{
		return ComposeKey(KeyPrefix) + id.Value.ToString(CultureInfo.InvariantCulture);
	}

	private string ComposeTargetAlias(UserId ownerId, CharacterId? characterId)
	{
		var target = characterId is null
			? "new"
			: characterId.Value.Value.ToString(CultureInfo.InvariantCulture);
		return ComposeKey($"characters:drafts:owner:{ownerId.Value}:character:{target}");
	}
}

internal sealed record CharacterDraftCacheEntry(
	CharacterDraftId Id,
	UserId OwnerId,
	CharacterId? CharacterId,
	CharacterData Data,
	int Version,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt,
	DateTimeOffset ExpiresAt)
{
	public static CharacterDraftCacheEntry FromAggregate(CharacterDraft draft)
	{
		return new(draft.Id, draft.OwnerId, draft.CharacterId, draft.Data, draft.Version, draft.CreatedAt, draft.UpdatedAt, draft.ExpiresAt);
	}

	public CharacterDraft ToAggregate()
	{
		return CharacterDraft.Restore(Id, OwnerId, CharacterId, Data, Version, CreatedAt, UpdatedAt, ExpiresAt);
	}
}
