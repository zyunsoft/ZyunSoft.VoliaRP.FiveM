using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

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

	internal Task<UserModel?> FindByIdentifiersAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		return GetByAliasAsync(ComposeIdentifiersKey(identifiers), IdKeyPrefix, cancellationToken);
	}

	internal Task<UserModel?> FindByAnyIdentifierAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		return GetByAnyAliasAsync(
			[
				ComposeFiveMKey(identifiers.FiveM),
				ComposeLicenseKey(identifiers.License),
				ComposeDiscordKey(identifiers.Discord)
			],
			IdKeyPrefix,
			cancellationToken);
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

	private const string IdKeyPrefix = "users:id:";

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
			ComposeDiscordKey(model.Discord),
			ComposeIdentifiersKey(model)
		];
	}

	private string ComposeIdentifiersKey(UserIdentifiers identifiers)
	{
		return ComposeIdentifiersKey(identifiers.FiveM, identifiers.License, identifiers.Discord);
	}

	private string ComposeIdentifiersKey(UserModel model)
	{
		return ComposeIdentifiersKey(model.FiveM, model.License, model.Discord);
	}

	private string ComposeIdentifiersKey(string fivem, string license, string discord)
	{
		return ComposeKey($"users:identifiers:{Escape(fivem)}:{Escape(license)}:{Escape(discord)}");
	}

	private string ComposeFiveMKey(string value)
	{
		return ComposeKey($"users:fivem:{Escape(value)}");
	}

	private string ComposeLicenseKey(string value)
	{
		return ComposeKey($"users:license:{Escape(value)}");
	}

	private string ComposeDiscordKey(string value)
	{
		return ComposeKey($"users:discord:{Escape(value)}");
	}

	private static string Escape(string value)
	{
		return Uri.EscapeDataString(value);
	}

}
