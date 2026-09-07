using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Persistence;

/// <summary>
/// Redis-кеш останнього погодного профілю.
/// </summary>
internal sealed class WeatherCurrentCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<WeatherCurrent>(connectionMultiplexer, jsonSerializerOptions, cacheOptions),
	IWeatherCurrentRepository
{
	private const string Key = "weather:current:v2";

	public Task<WeatherCurrent?> GetAsync(CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeKey(Key), cancellationToken);
	}

	internal Task StoreAsync(
		WeatherCurrent current,
		TimeSpan timeToLive,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(current);
		return StoreModelAsync(current, timeToLive, cancellationToken);
	}

	protected override string GetModelKey(WeatherCurrent model)
	{
		return ComposeKey(Key);
	}

	protected override string GetModelKeyPrefix()
	{
		return Key;
	}
}
