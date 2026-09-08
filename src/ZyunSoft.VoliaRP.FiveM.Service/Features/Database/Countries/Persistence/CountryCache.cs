using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence;

/// <summary>
/// Redis-кеш довідника країн.
/// </summary>
internal sealed class CountryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CountryCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "countries:country:";
	private static readonly TimeSpan CacheTimeToLive = TimeSpan.FromHours(1);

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
			new CountryCacheModel
			{
				CountryCode = countryCode.Value,
				IsFound = country is not null,
				CountryId = country?.Id.Value
			},
			CacheTimeToLive,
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
