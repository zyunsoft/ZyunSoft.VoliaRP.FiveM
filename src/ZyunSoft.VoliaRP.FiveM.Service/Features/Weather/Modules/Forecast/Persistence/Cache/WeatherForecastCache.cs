using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Cache;

/// <summary>
/// Redis-кеш останнього прогнозу погоди.
/// </summary>
internal sealed class WeatherForecastCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<WeatherForecastCacheOptions> forecastCacheOptions)
	: WeatherCache<WeatherForecast>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	protected override string CacheKey => "weather:forecast";

	protected override TimeSpan TimeToLive { get; } = forecastCacheOptions.Value.TimeToLive;

	internal Task StoreAsync(WeatherForecast forecast, CancellationToken cancellationToken = default)
	{
		return StoreModelAsync(forecast, cancellationToken);
	}
}
