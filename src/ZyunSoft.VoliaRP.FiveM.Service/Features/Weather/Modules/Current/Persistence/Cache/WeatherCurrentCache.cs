using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Cache;

/// <summary>
/// Redis-кеш поточного погодного агрегату для споживачів фічі.
/// </summary>
internal sealed class WeatherCurrentCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<WeatherCurrentCacheOptions> currentCacheOptions)
	: WeatherCache<WeatherCurrent>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	protected override string CacheKey => "weather:current";

	protected override TimeSpan TimeToLive { get; } = currentCacheOptions.Value.TimeToLive;

	internal Task StoreAsync(WeatherCurrent current, CancellationToken cancellationToken = default)
	{
		return StoreModelAsync(current, cancellationToken);
	}
}
