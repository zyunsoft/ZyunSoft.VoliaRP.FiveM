using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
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

	public Task<UserCacheEntry?> FindByIdentityUserIdAsync(
		IdentityUserId identityUserId,
		CancellationToken cancellationToken = default)
	{
		return GetByAliasAsync(ComposeIdentityUserIdKey(identityUserId), cancellationToken);
	}

	public Task<UserCacheEntry?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	public Task<UserCacheEntry?> FindBySocialClubIdAsync(
		SocialClubId socialClubId,
		CancellationToken cancellationToken = default)
	{
		return GetByAliasAsync(ComposeSocialClubIdKey(socialClubId), cancellationToken);
	}

	public Task<UserCacheEntry?> FindByDiscordIdAsync(
		DiscordId discordId,
		CancellationToken cancellationToken = default)
	{
		return GetByAliasAsync(ComposeDiscordIdKey(discordId), cancellationToken);
	}

	public Task StoreAsync(User user, CancellationToken cancellationToken = default)
	{
		if (user is null)
		{
			throw new UserRequiredException();
		}
		List<string> aliases = [ComposeIdentityUserIdKey(user.Data.IdentityUserId)];
		if (user.Data.SocialClubId is not null)
		{
			aliases.Add(ComposeSocialClubIdKey(user.Data.SocialClubId.Value));
		}

		aliases.Add(ComposeDiscordIdKey(user.Data.DiscordId));

		return StoreAsync(
			ComposeIdKey(user.Id),
			new UserCacheEntry(user.Id, user.Data),
			[.. aliases],
			cancellationToken: cancellationToken);
	}

	private string ComposeIdKey(UserId id)
	{
		return ComposeKey(ModelKeyPrefix) + id.Value.ToString(CultureInfo.InvariantCulture);
	}

	private string ComposeIdentityUserIdKey(IdentityUserId identityUserId)
	{
		return ComposeKey($"users:identity-user-id:{identityUserId.Value:D}".ToLowerInvariant());
	}

	private string ComposeSocialClubIdKey(SocialClubId socialClubId)
	{
		return ComposeKey($"users:social-club-id:{socialClubId.Value}");
	}

	private string ComposeDiscordIdKey(DiscordId discordId)
	{
		return ComposeKey($"users:discord-id:{discordId.Value}");
	}
}

internal sealed record UserCacheEntry(
	UserId Id,
	UserData Data)
{
	public User ToAggregate()
	{
		return User.Restore(Id, Data);
	}
}
