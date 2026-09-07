using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Values.CountryCode;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Persistence;

/// <summary>
/// Redis-кеш перевірок списку заблокованих країн.
/// </summary>
internal sealed class BlockedCountryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<BlockedCountryCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "blocked-countries:blocked:";
	private static readonly TimeSpan CacheTimeToLive = TimeSpan.FromMinutes(5);

	internal Task<BlockedCountryCacheModel?> FindAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeCountryKey(countryCode), cancellationToken);
	}

	internal Task StoreAsync(
		CountryCode countryCode,
		bool isBlocked,
		CancellationToken cancellationToken = default)
	{
		return StoreModelAsync(
			new BlockedCountryCacheModel
			{
				CountryCode = countryCode.Value,
				IsBlocked = isBlocked
			},
			CacheTimeToLive,
			cancellationToken);
	}

	protected override string GetModelKey(BlockedCountryCacheModel model)
	{
		return ComposeCountryKey(model.CountryCode);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeCountryKey(CountryCode countryCode)
	{
		return ComposeCountryKey(countryCode.Value);
	}

	private string ComposeCountryKey(string countryCode)
	{
		return ComposeKey(KeyPrefix + countryCode);
	}
}
