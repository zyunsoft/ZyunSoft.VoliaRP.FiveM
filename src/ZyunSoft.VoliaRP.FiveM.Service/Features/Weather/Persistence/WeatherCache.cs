using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;

/// <summary>
/// Redis-кеш останнього погодного профілю.
/// </summary>
internal sealed class WeatherCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<WeatherProfile>(connectionMultiplexer, jsonSerializerOptions, cacheOptions),
	IWeatherSnapshotReader
{
	private const string Key = "weather:current";

	public Task<WeatherProfile?> GetCurrentAsync(CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeKey(Key), cancellationToken);
	}

	internal Task StoreAsync(
		WeatherProfile profile,
		TimeSpan timeToLive,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(profile);
		return StoreModelAsync(profile, timeToLive, cancellationToken);
	}

	protected override string GetModelKey(WeatherProfile model)
	{
		return ComposeKey(Key);
	}

	protected override string GetModelKeyPrefix()
	{
		return Key;
	}
}
