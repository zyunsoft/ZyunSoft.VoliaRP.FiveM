using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;

/// <summary>
/// Спільна основа Redis-кешів погодної фічі.
/// </summary>
internal abstract class WeatherCache<TModel>(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<TModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
	where TModel : class
{
	protected abstract string CacheKey { get; }

	protected abstract TimeSpan TimeToLive { get; }

	/// <summary>
	/// Redis є єдиним сховищем стану погоди, тому помилки читання і запису треба показувати.
	/// </summary>
	protected override bool SuppressFailures => false;

	public Task<TModel?> FindAsync(CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeKey(CacheKey), cancellationToken);
	}

	protected Task StoreModelAsync(
		TModel model,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);
		return StoreModelAsync(model, TimeToLive, cancellationToken);
	}

	protected override string GetModelKey(TModel model)
	{
		return ComposeKey(CacheKey);
	}

	protected override string GetModelKeyPrefix()
	{
		return CacheKey;
	}
}
