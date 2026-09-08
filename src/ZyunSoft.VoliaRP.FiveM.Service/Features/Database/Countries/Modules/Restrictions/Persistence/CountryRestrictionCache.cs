using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence.Models;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence;

/// <summary>
/// Redis-кеш обмежень країн.
/// </summary>
internal sealed class CountryRestrictionCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CountryRestrictionCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "countries:restrictions:";
	private static readonly TimeSpan CacheTimeToLive = TimeSpan.FromMinutes(5);

	internal Task<CountryRestrictionCacheModel?> FindAsync(
		CountryId countryId,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeCountryKey(countryId), cancellationToken);
	}

	internal Task StoreAsync(
		CountryId countryId,
		CountryRestriction? restriction,
		CancellationToken cancellationToken = default)
	{
		return StoreModelAsync(
			new CountryRestrictionCacheModel
			{
				CountryId = countryId.Value,
				IsRestricted = restriction is not null,
				Reason = restriction?.Reason
			},
			CacheTimeToLive,
			cancellationToken);
	}

	protected override string GetModelKey(CountryRestrictionCacheModel model)
	{
		return ComposeCountryKey(model.CountryId);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeCountryKey(CountryId countryId)
	{
		return ComposeCountryKey(countryId.Value);
	}

	private string ComposeCountryKey(long countryId)
	{
		return ComposeKey(KeyPrefix + countryId.ToString(CultureInfo.InvariantCulture));
	}
}
