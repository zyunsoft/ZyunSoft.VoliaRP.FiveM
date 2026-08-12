using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

/// <summary>
/// Базовий Redis-кеш моделі з основним ключем і alias-ключами.
/// </summary>
internal abstract class RedisCache<TModel>(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
{
	private const string AliasesSuffix = ":aliases";

	private const string GetModelByAliasScript = """
		local modelId = redis.call('GET', KEYS[1])
		if not modelId then
			return nil
		end

		return redis.call('GET', modelId)
		""";

	private readonly IDatabase database = connectionMultiplexer.GetDatabase();
	private readonly JsonSerializerOptions jsonSerializerOptions = jsonSerializerOptions;
	private readonly CacheOptions options = cacheOptions.Value;

	protected async Task<TModel?> GetAsync(string key, CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(key);
		cancellationToken.ThrowIfCancellationRequested();

		try
		{
			RedisValue value = await database.StringGetAsync(key);
			return value.IsNullOrEmpty
				? default
				: JsonSerializer.Deserialize<TModel>(value.ToString(), jsonSerializerOptions);
		}
		catch (Exception exception) when (exception is RedisException or JsonException)
		{
			return default;
		}
	}

	protected async Task<TModel?> GetByAliasAsync(
		string aliasKey,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(aliasKey);
		cancellationToken.ThrowIfCancellationRequested();

		try
		{
			RedisResult result = await database.ScriptEvaluateAsync(
				GetModelByAliasScript,
				[aliasKey],
				[]);

			return result.IsNull
				? default
				: JsonSerializer.Deserialize<TModel>(result.ToString(), jsonSerializerOptions);
		}
		catch (Exception exception) when (exception is RedisException or JsonException)
		{
			return default;
		}
	}

	protected async Task StoreAsync(
		string key,
		TModel model,
		IReadOnlyCollection<string> aliases,
		TimeSpan? timeToLive = null,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(key);
		ArgumentNullException.ThrowIfNull(model);
		ArgumentNullException.ThrowIfNull(aliases);
		cancellationToken.ThrowIfCancellationRequested();

		try
		{
			TimeSpan ttl = timeToLive ?? options.TimeToLive;
			var json = JsonSerializer.Serialize(model, jsonSerializerOptions);
			_ = await database.StringSetAsync(key, json, ttl);

			foreach (var alias in aliases.Where(static value => !string.IsNullOrWhiteSpace(value)))
			{
				_ = await database.StringSetAsync(alias, key, ttl);
			}
		}
		catch (Exception exception) when (exception is RedisException or JsonException)
		{
			// Redis є прискорювачем. Недоступність кешу не повинна ламати PostgreSQL-операцію.
		}
	}

	protected string ComposeKey(string key)
	{
		return options.ComposeKey(key);
	}

	protected static string ComposeAliasesKey(string modelKey)
	{
		return $"{modelKey.Trim()}{AliasesSuffix}";
	}
}
