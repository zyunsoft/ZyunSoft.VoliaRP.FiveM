using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

/// <summary>
/// Redis-кеш локальних користувачів Service.
/// </summary>
internal sealed class UserCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<UserCacheEntry>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string ModelKeyPrefix = "users:id:";

	public Task<UserCacheEntry?> FindByExternalIdAsync(
		Guid externalId,
		CancellationToken cancellationToken = default)
	{
		return GetByAliasAsync(ComposeExternalIdKey(externalId), cancellationToken);
	}

	public Task<UserCacheEntry?> FindByIdAsync(
		long id,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	public Task<UserCacheEntry?> FindBySocialClubIdAsync(
		string socialClubId,
		CancellationToken cancellationToken = default)
	{
		if (string.IsNullOrWhiteSpace(socialClubId))
		{
			throw new UserSocialClubIdRequiredException();
		}

		return GetByAliasAsync(ComposeSocialClubIdKey(socialClubId), cancellationToken);
	}

	public Task<UserCacheEntry?> FindByDiscordIdAsync(
		string discordId,
		CancellationToken cancellationToken = default)
	{
		if (string.IsNullOrWhiteSpace(discordId))
		{
			throw new UserDiscordIdRequiredException();
		}

		return GetByAliasAsync(ComposeDiscordIdKey(discordId), cancellationToken);
	}

	public Task StoreAsync(User user, CancellationToken cancellationToken = default)
	{
		if (user is null)
		{
			throw new UserRequiredException();
		}
		var aliases = new List<string> { ComposeExternalIdKey(user.Data.ExternalId) };
		if (user.Data.SocialClubId is not null)
		{
			aliases.Add(ComposeSocialClubIdKey(user.Data.SocialClubId));
		}

		if (user.Data.DiscordId is not null)
		{
			aliases.Add(ComposeDiscordIdKey(user.Data.DiscordId));
		}

		return StoreAsync(
			ComposeIdKey(user.Id),
			new UserCacheEntry(user.Id, user.Data),
			[.. aliases],
			cancellationToken: cancellationToken);
	}

	private string ComposeIdKey(long id)
	{
		return ComposeKey(ModelKeyPrefix) + id.ToString(CultureInfo.InvariantCulture);
	}

	private string ComposeExternalIdKey(Guid externalId)
	{
		return ComposeKey($"users:external-id:{externalId:D}".ToLowerInvariant());
	}

	private string ComposeSocialClubIdKey(string socialClubId)
	{
		return ComposeKey($"users:social-club-id:{socialClubId.Trim()}");
	}

	private string ComposeDiscordIdKey(string discordId)
	{
		return ComposeKey($"users:discord-id:{discordId.Trim()}");
	}
}

internal sealed record UserCacheEntry(
	long Id,
	UserData Data)
{
	public User ToAggregate()
	{
		return User.Restore(Id, Data);
	}
}
