using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows.Persistence;

/// <summary>Redis-кеш authorization flows.</summary>
internal sealed class AuthFlowCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
{
	private static readonly TimeSpan FlowLifetime = TimeSpan.FromMinutes(15);
	private readonly IDatabase database = connectionMultiplexer.GetDatabase();
	private readonly JsonSerializerOptions jsonSerializerOptions = jsonSerializerOptions;
	private readonly CacheOptions cacheOptions = cacheOptions.Value;

	public async Task<AuthFlow> SaveAsync(AuthFlow flow, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(flow);
		cancellationToken.ThrowIfCancellationRequested();
		_ = await database.StringSetAsync(ComposeKey(flow.Target, flow.Id), JsonSerializer.Serialize(flow, jsonSerializerOptions), FlowLifetime);
		return flow;
	}

	public async Task<AuthFlow?> FindAsync(AuthFlowTarget target, AuthFlowId flowId, CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		RedisValue value = await database.StringGetAsync(ComposeKey(target, flowId));
		return value.IsNullOrEmpty ? null : JsonSerializer.Deserialize<AuthFlow>(value.ToString(), jsonSerializerOptions);
	}

	public async Task<bool> RemoveAsync(AuthFlowTarget target, AuthFlowId flowId, CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		return await database.KeyDeleteAsync(ComposeKey(target, flowId));
	}

	private string ComposeKey(AuthFlowTarget target, AuthFlowId flowId)
	{
		return cacheOptions.ComposeKey($"auth-flows:{target.ToString().ToLowerInvariant()}:{flowId.Value:D}");
	}
}
