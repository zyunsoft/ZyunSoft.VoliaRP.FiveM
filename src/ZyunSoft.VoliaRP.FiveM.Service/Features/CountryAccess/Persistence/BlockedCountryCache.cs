using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence;

/// <summary>
/// Redis-кеш перевірок списку заблокованих країн.
/// </summary>
internal sealed class BlockedCountryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<CountryAccessOptions> countryAccessOptions)
	: RedisCache<BlockedCountryCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "country-access:blocked:";

	private readonly CountryAccessOptions options = countryAccessOptions.Value;

	internal Task<BlockedCountryCacheModel?> FindAsync(
		string countryCode,
		CancellationToken cancellationToken = default)
	{
		var normalizedCode = CountryCode.Normalize(countryCode);
		return normalizedCode is null
			? Task.FromResult<BlockedCountryCacheModel?>(null)
			: GetAsync(ComposeCountryKey(normalizedCode), cancellationToken);
	}

	internal Task StoreAsync(
		string countryCode,
		bool isBlocked,
		CancellationToken cancellationToken = default)
	{
		var normalizedCode = CountryCode.Normalize(countryCode)
			?? throw new ArgumentException("Код країни має складатися з двох символів.", nameof(countryCode));

		return StoreModelAsync(
			new BlockedCountryCacheModel
			{
				CountryCode = normalizedCode,
				IsBlocked = isBlocked
			},
			options.BlockedCountryCacheTimeToLive,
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

	private string ComposeCountryKey(string countryCode)
	{
		return ComposeKey(KeyPrefix + countryCode);
	}
}
