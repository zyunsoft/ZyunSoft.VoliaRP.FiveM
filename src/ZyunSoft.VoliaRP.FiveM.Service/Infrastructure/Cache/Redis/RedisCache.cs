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

		return redis.call('GET', ARGV[1] .. modelId)
		""";

	private const string GetModelByAnyAliasScript = """
		for index = 1, #KEYS do
			local modelId = redis.call('GET', KEYS[index])
			if modelId then
				return redis.call('GET', ARGV[1] .. modelId)
			end
		end

		return nil
		""";

	private const string StoreModelScript = """
		local previousAliases = redis.call('SMEMBERS', KEYS[2])
		for _, aliasKey in ipairs(previousAliases) do
			if redis.call('GET', aliasKey) == ARGV[3] then
				redis.call('DEL', aliasKey)
			end
		end

		redis.call('DEL', KEYS[2])
		redis.call('SET', KEYS[1], ARGV[1], 'PX', ARGV[2])

		for index = 3, #KEYS do
			local previousModelId = redis.call('GET', KEYS[index])
			if previousModelId and (ARGV[4] .. previousModelId) ~= KEYS[1] then
				redis.call('SREM', ARGV[4] .. previousModelId .. ARGV[5], KEYS[index])
			end

			redis.call('SET', KEYS[index], ARGV[3], 'PX', ARGV[2])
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
			local aliasValue = redis.call('GET', aliasKey)
			if aliasValue and (ARGV[1] .. aliasValue) == KEYS[1] then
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
		string modelKeyPrefix,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(aliasKey);
		ArgumentException.ThrowIfNullOrWhiteSpace(modelKeyPrefix);
		cancellationToken.ThrowIfCancellationRequested();

		try
		{
			RedisResult result = await database.ScriptEvaluateAsync(
				GetModelByAliasScript,
				[aliasKey],
				[ComposeKey(modelKeyPrefix)]);

			return result.IsNull
				? default
				: JsonSerializer.Deserialize<TModel>(result.ToString(), jsonSerializerOptions);
		}
		catch (Exception exception) when (SuppressFailures && exception is RedisException or JsonException)
		{
			return default;
		}
	}

	protected async Task<TModel?> GetByAnyAliasAsync(
		IEnumerable<string> aliasKeys,
		string modelKeyPrefix,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(aliasKeys);
		ArgumentException.ThrowIfNullOrWhiteSpace(modelKeyPrefix);
		cancellationToken.ThrowIfCancellationRequested();

		RedisKey[] keys = [.. aliasKeys
			.Where(static key => !string.IsNullOrWhiteSpace(key))
			.Select(key => (RedisKey)key.Trim())
			.Distinct()];

		if (keys.Length == 0)
		{
			return default;
		}

		try
		{
			RedisResult result = await database.ScriptEvaluateAsync(
				GetModelByAnyAliasScript,
				keys,
				[ComposeKey(modelKeyPrefix)]);

			return result.IsNull
				? default
				: JsonSerializer.Deserialize<TModel>(result.ToString(), jsonSerializerOptions);
		}
		catch (Exception exception) when (SuppressFailures && exception is RedisException or JsonException)
		{
			return default;
		}
	}

	protected async Task StoreModelAsync(
		TModel model,
		TimeSpan? timeToLive = null,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);
		cancellationToken.ThrowIfCancellationRequested();

		try
		{
			string key = GetModelKey(model);
			string? aliasValue = GetAliasValue(model);
			string[] aliases = [.. GetAliases(model)
				.Where(static value => !string.IsNullOrWhiteSpace(value))
				.Select(static value => value.Trim())
				.Where(value => !string.Equals(value, key, StringComparison.Ordinal))
				.Distinct(StringComparer.Ordinal)];

			TimeSpan ttl = timeToLive ?? options.TimeToLive;
			var ttlMilliseconds = checked((long)Math.Ceiling(ttl.TotalMilliseconds));
			if (ttlMilliseconds <= 0)
			{
				throw new ArgumentOutOfRangeException(nameof(timeToLive), "TTL має бути більшим за нуль.");
			}

			RedisKey[] keys = [key, ComposeAliasesKey(key), .. aliases];
			RedisValue[] values = [
				JsonSerializer.Serialize(model, jsonSerializerOptions),
				ttlMilliseconds,
				aliasValue ?? string.Empty,
				ComposeKey(GetModelKeyPrefix()),
				AliasesSuffix
			];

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
				[ComposeKey(GetModelKeyPrefix())]);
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

	/// <summary>
	/// Формує ключ моделі в кеші.
	/// </summary>
	/// <param name="model">Модель.</param>
	/// <returns>Повний ключ моделі.</returns>
	protected abstract string GetModelKey(TModel model);

	/// <summary>
	/// Повертає префікс ключа моделі без ідентифікатора.
	/// </summary>
	/// <returns>Локальний префікс ключа.</returns>
	protected abstract string GetModelKeyPrefix();

	/// <summary>
	/// Повертає значення, на яке повинні вказувати alias-и.
	/// </summary>
	/// <param name="model">Модель.</param>
	/// <returns>Значення alias-ів.</returns>
	protected virtual string? GetAliasValue(TModel model)
	{
		ArgumentNullException.ThrowIfNull(model);
		return null;
	}

	/// <summary>
	/// Повертає alias-и моделі.
	/// </summary>
	/// <param name="model">Модель.</param>
	/// <returns>Alias-и.</returns>
	protected virtual IEnumerable<string> GetAliases(TModel model)
	{
		ArgumentNullException.ThrowIfNull(model);
		return [];
	}
}
