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

	private const string StoreModelScript = """
		local previousAliases = redis.call('SMEMBERS', KEYS[2])
		for _, aliasKey in ipairs(previousAliases) do
			if redis.call('GET', aliasKey) == KEYS[1] then
				redis.call('DEL', aliasKey)
			end
		end

		redis.call('DEL', KEYS[2])
		redis.call('SET', KEYS[1], ARGV[1], 'PX', ARGV[2])

		for index = 3, #KEYS do
			local previousModelKey = redis.call('GET', KEYS[index])
			if previousModelKey and previousModelKey ~= KEYS[1] then
				redis.call('SREM', previousModelKey .. ARGV[3], KEYS[index])
			end

			redis.call('SET', KEYS[index], KEYS[1], 'PX', ARGV[2])
			redis.call('SADD', KEYS[2], KEYS[index])
		end

		if #KEYS > 2 then
			redis.call('PEXPIRE', KEYS[2], ARGV[2])
		end

		return 1
		""";

	private const string RemoveModelScript = """
		local aliases = redis.call('SMEMBERS', KEYS[2])
		for _, aliasKey in ipairs(aliases) do
			if redis.call('GET', aliasKey) == KEYS[1] then
				redis.call('DEL', aliasKey)
			end
		end

		redis.call('DEL', KEYS[2])
		return redis.call('DEL', KEYS[1])
		""";

	private readonly IDatabase database = connectionMultiplexer.GetDatabase();
	private readonly JsonSerializerOptions jsonSerializerOptions = jsonSerializerOptions;
	private readonly CacheOptions options = cacheOptions.Value;

	/// <summary>
	/// Кеші поверх постійного сховища можуть деградувати без помилки операції.
	/// Сховища, для яких Redis є джерелом істини, мають перевизначити значення на false.
	/// </summary>
	protected virtual bool SuppressFailures => true;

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
		catch (Exception exception) when (SuppressFailures && exception is RedisException or JsonException)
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
		catch (Exception exception) when (SuppressFailures && exception is RedisException or JsonException)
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
			var ttlMilliseconds = checked((long)Math.Ceiling(ttl.TotalMilliseconds));
			if (ttlMilliseconds <= 0)
			{
				throw new ArgumentOutOfRangeException(nameof(timeToLive), "TTL має бути більшим за нуль.");
			}

			string[] normalizedAliases = [.. aliases
				.Where(static value => !string.IsNullOrWhiteSpace(value))
				.Select(static value => value.Trim())
				.Where(value => !string.Equals(value, key, StringComparison.Ordinal))
				.Distinct(StringComparer.Ordinal)];
			RedisKey[] keys = [key, ComposeAliasesKey(key), .. normalizedAliases];
			RedisValue[] values = [JsonSerializer.Serialize(model, jsonSerializerOptions), ttlMilliseconds, AliasesSuffix];

			_ = await database.ScriptEvaluateAsync(StoreModelScript, keys, values);
		}
		catch (Exception exception) when (SuppressFailures && exception is RedisException or JsonException)
		{
			// Redis є прискорювачем. Недоступність кешу не повинна ламати PostgreSQL-операцію.
		}
	}

	protected async Task<bool> RemoveModelAsync(
		string key,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(key);
		cancellationToken.ThrowIfCancellationRequested();

		try
		{
			RedisResult result = await database.ScriptEvaluateAsync(
				RemoveModelScript,
				[key, ComposeAliasesKey(key)],
				[]);
			return (long)result > 0;
		}
		catch (Exception exception) when (SuppressFailures && exception is RedisException)
		{
			return false;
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
