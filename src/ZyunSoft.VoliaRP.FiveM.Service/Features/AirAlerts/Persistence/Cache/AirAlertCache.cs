using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Cache;

/// <summary>Redis-кеш останнього валідного стану; помилки Redis не перетворюються на «тривог немає».</summary>
internal sealed class AirAlertCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<AirAlertCacheOptions> airAlertCacheOptions)
	: RedisCache<AirAlertCurrent>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string CacheKey = "air-alerts:current";
	private readonly TimeSpan timeToLive = airAlertCacheOptions.Value.TimeToLive;

	protected override bool SuppressFailures => false;

	public Task<AirAlertCurrent?> FindAsync(CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeKey(CacheKey), cancellationToken);
	}

	public Task StoreAsync(AirAlertCurrent current, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(current);
		return StoreModelAsync(current, timeToLive, cancellationToken);
	}

	protected override string GetModelKey(AirAlertCurrent model)
	{
		return ComposeKey(CacheKey);
	}

	protected override string GetModelKeyPrefix()
	{
		return CacheKey;
	}
}
