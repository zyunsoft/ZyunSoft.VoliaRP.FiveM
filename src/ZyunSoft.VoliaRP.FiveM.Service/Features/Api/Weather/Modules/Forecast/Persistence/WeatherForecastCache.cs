using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Persistence;

/// <summary>
/// Redis-кеш останнього прогнозу погоди.
/// </summary>
internal sealed class WeatherForecastCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<WeatherForecast>(connectionMultiplexer, jsonSerializerOptions, cacheOptions),
	IWeatherForecastRepository
{
	private const string Key = "weather:forecast";

	public Task<WeatherForecast?> FindAsync(CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeKey(Key), cancellationToken);
	}

	internal Task StoreAsync(
		WeatherForecast forecast,
		TimeSpan timeToLive,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(forecast);
		return StoreModelAsync(forecast, timeToLive, cancellationToken);
	}

	protected override string GetModelKey(WeatherForecast model)
	{
		return ComposeKey(Key);
	}

	protected override string GetModelKeyPrefix()
	{
		return Key;
	}
}
