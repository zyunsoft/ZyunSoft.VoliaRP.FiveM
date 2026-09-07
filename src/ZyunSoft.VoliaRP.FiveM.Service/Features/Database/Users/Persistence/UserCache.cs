using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence;

/// <summary>
/// Redis-кеш користувачів. Дані зберігаються за UserId, а alias-и містять лише UserId.
/// </summary>
internal sealed class UserCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<UserModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	internal Task<UserModel?> FindByIdAsync(long id, CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	internal Task StoreAsync(UserModel model, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);

		return StoreModelAsync(model, cancellationToken: cancellationToken);
	}

	internal Task<bool> RemoveByIdAsync(long id, CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeIdKey(id), cancellationToken);
	}

	private const string IdKeyPrefix = "users:v2:id:";

	private string ComposeIdKey(long id)
	{
		return ComposeKey(IdKeyPrefix) + id.ToString(CultureInfo.InvariantCulture);
	}

	protected override string GetModelKey(UserModel model)
	{
		return ComposeIdKey(model.Id);
	}

	protected override string GetModelKeyPrefix()
	{
		return IdKeyPrefix;
	}

	protected override string? GetAliasValue(UserModel model)
	{
		return model.Id.ToString(CultureInfo.InvariantCulture);
	}

	protected override IEnumerable<string> GetAliases(UserModel model)
	{
		return
		[
			ComposeFiveMKey(model.FiveM),
			ComposeLicenseKey(model.License),
			ComposeDiscordKey(model.Discord)
		];
	}

	private string ComposeFiveMKey(string value)
	{
		return ComposeKey($"users:v2:fivem:{Escape(value)}");
	}

	private string ComposeLicenseKey(string value)
	{
		return ComposeKey($"users:v2:license:{Escape(value)}");
	}

	private string ComposeDiscordKey(string value)
	{
		return ComposeKey($"users:v2:discord:{Escape(value)}");
	}

	private static string Escape(string value)
	{
		return Uri.EscapeDataString(value);
	}
}
