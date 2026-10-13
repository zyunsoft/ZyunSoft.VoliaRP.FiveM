using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

/// <summary>
/// Redis-кеш користувачів. Дані зберігаються за GUID інвентаря користувача.
/// </summary>
internal sealed class UserCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<UserModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	internal Task<UserModel?> FindByIdAsync(Guid id, CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	internal Task StoreAsync(UserModel model, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);

		return StoreModelAsync(model, cancellationToken: cancellationToken);
	}

	internal Task<bool> RemoveByIdAsync(Guid id, CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeIdKey(id), cancellationToken);
	}

	private const string IdKeyPrefix = "users:v4:id:";

	private string ComposeIdKey(Guid id)
	{
		return ComposeKey(IdKeyPrefix) + id.ToString("N");
	}

	protected override string GetModelKey(UserModel model)
	{
		return ComposeIdKey(model.UserId);
	}

	protected override string GetModelKeyPrefix()
	{
		return IdKeyPrefix;
	}

	protected override string? GetAliasValue(UserModel model)
	{
		return model.UserId.ToString("N");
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
		return ComposeKey($"users:v4:fivem:{Escape(value)}");
	}

	private string ComposeLicenseKey(string value)
	{
		return ComposeKey($"users:v4:license:{Escape(value)}");
	}

	private string ComposeDiscordKey(string value)
	{
		return ComposeKey($"users:v4:discord:{Escape(value)}");
	}

	private static string Escape(string value)
	{
		return Uri.EscapeDataString(value);
	}
}
