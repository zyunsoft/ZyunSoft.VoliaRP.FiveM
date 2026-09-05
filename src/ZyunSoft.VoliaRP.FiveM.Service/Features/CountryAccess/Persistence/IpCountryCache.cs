using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence;

/// <summary>
/// Redis-кеш визначених країн за IP-адресами.
/// </summary>
internal sealed class IpCountryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<CountryAccessOptions> countryAccessOptions)
	: RedisCache<IpCountryCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "country-access:ip:";

	private readonly CountryAccessOptions options = countryAccessOptions.Value;

	internal Task<IpCountryCacheModel?> FindAsync(
		string ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(ipAddress);

		return GetAsync(ComposeIpKey(Hash(ipAddress)), cancellationToken);
	}

	internal Task StoreAsync(
		string ipAddress,
		string? countryCode,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(ipAddress);

		return StoreModelAsync(
			new IpCountryCacheModel
			{
				IpHash = Hash(ipAddress),
				CountryCode = countryCode
			},
			options.IpCountryCacheTimeToLive,
			cancellationToken);
	}

	protected override string GetModelKey(IpCountryCacheModel model)
	{
		return ComposeIpKey(model.IpHash);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeIpKey(string hash)
	{
		return ComposeKey(KeyPrefix + hash);
	}

	private static string Hash(string value)
	{
		return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(value)));
	}
}
