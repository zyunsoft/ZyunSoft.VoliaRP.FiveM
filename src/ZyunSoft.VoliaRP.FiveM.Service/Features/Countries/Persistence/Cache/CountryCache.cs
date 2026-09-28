using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Cache;

/// <summary>
/// Redis-кеш довідника країн.
/// </summary>
internal sealed class CountryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<CountryCacheOptions> countryCacheOptions)
	: RedisCache<CountryCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "countries:country:";

	internal Task<CountryCacheModel?> FindAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeCountryKey(countryCode), cancellationToken);
	}

	internal Task StoreAsync(
		CountryCode countryCode,
		Country? country,
		CancellationToken cancellationToken = default)
	{
		return StoreModelAsync(
			CountryCacheModel.FromDomain(countryCode, country),
			countryCacheOptions.Value.TimeToLive,
			cancellationToken);
	}

	protected override string GetModelKey(CountryCacheModel model)
	{
		return ComposeKey(KeyPrefix + model.CountryCode);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeCountryKey(CountryCode countryCode)
	{
		return ComposeKey(KeyPrefix + countryCode.Value);
	}
}
