using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Cache;

/// <summary>
/// Redis-кеш відповідей ipquery.io за IP-адресами.
/// </summary>
internal sealed class IpQueryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<IpQueryCacheOptions> ipQueryCacheOptions)
	: RedisCache<IpQueryCacheModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "ip-query:ip:";

	internal Task<IpQueryCacheModel?> FindAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ipAddress);

		return GetAsync(ComposeIpKey(Hash(ipAddress)), cancellationToken);
	}

	internal Task StoreAsync(
		IPAddress ipAddress,
		IpQuery? data,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ipAddress);

		return StoreModelAsync(
			new IpQueryCacheModel
			{
				IpHash = Hash(ipAddress),
				Data = data
			},
			ipQueryCacheOptions.Value.TimeToLive,
			cancellationToken);
	}

	protected override string GetModelKey(IpQueryCacheModel model)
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

	private static string Hash(IPAddress value)
	{
		return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(value.ToString())));
	}
}
