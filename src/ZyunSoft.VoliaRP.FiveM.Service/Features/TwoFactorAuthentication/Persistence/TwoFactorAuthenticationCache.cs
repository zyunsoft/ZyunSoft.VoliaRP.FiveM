using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication.Persistence;

/// <summary>Redis-сховище короткочасних 2FA challenge.</summary>
internal sealed class TwoFactorAuthenticationCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IOptions<TwoFactorAuthenticationOptions> twoFactorAuthenticationOptions)
	: RedisCache<TwoFactorChallenge>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string CreateOrGetScript = """
		local existingModelKey = redis.call('GET', KEYS[3])
		if existingModelKey then
			local existing = redis.call('GET', existingModelKey)
			if existing then
				return existing
			end
			redis.call('DEL', KEYS[3])
		end

		redis.call('SET', KEYS[1], ARGV[1], 'PX', ARGV[2])
		redis.call('SET', KEYS[3], KEYS[1], 'PX', ARGV[2])
		redis.call('SADD', KEYS[2], KEYS[3])
		redis.call('PEXPIRE', KEYS[2], ARGV[2])
		return ARGV[1]
		""";

	private const string BeginVerificationScript = """
		local value = redis.call('GET', KEYS[1])
		if not value then return nil end
		local model = cjson.decode(value)
		if model.status ~= 0 or model.sessionId ~= ARGV[1] or model.correlationId ~= ARGV[2] then
			return nil
		end
		model.status = 1
		local updated = cjson.encode(model)
		redis.call('SET', KEYS[1], updated, 'KEEPTTL')
		return updated
		""";

	private const string CompleteVerificationScript = """
		local value = redis.call('GET', KEYS[1])
		if not value then return nil end
		local model = cjson.decode(value)
		if model.status ~= 1 then return nil end
		if ARGV[1] == '1' then
			model.status = 2
			model.verifiedAt = ARGV[2]
		else
			model.attemptCount = (model.attemptCount or 0) + 1
			if model.attemptCount >= model.maximumAttempts then
				model.status = 4
			else
				model.status = 0
			end
		end
		local updated = cjson.encode(model)
		redis.call('SET', KEYS[1], updated, 'KEEPTTL')
		return updated
		""";

	private const string ReleaseVerificationScript = """
		local value = redis.call('GET', KEYS[1])
		if not value then return 0 end
		local model = cjson.decode(value)
		if model.status ~= 1 then return 0 end
		model.status = 0
		redis.call('SET', KEYS[1], cjson.encode(model), 'KEEPTTL')
		return 1
		""";

	private const string ConsumeScript = """
		local value = redis.call('GET', KEYS[1])
		if not value then return 0 end
		local model = cjson.decode(value)
		if model.status ~= 2 or model.sessionId ~= ARGV[1] or model.purpose ~= tonumber(ARGV[2]) or model.correlationId ~= ARGV[3] then
			return 0
		end
		local aliases = redis.call('SMEMBERS', KEYS[2])
		for _, aliasKey in ipairs(aliases) do
			if redis.call('GET', aliasKey) == KEYS[1] then
				redis.call('DEL', aliasKey)
			end
		end
		redis.call('DEL', KEYS[2])
		redis.call('DEL', KEYS[1])
		return 1
		""";
	private readonly IDatabase database = connectionMultiplexer.GetDatabase();
	private readonly JsonSerializerOptions jsonSerializerOptions = jsonSerializerOptions;
	private readonly TwoFactorAuthenticationOptions options = twoFactorAuthenticationOptions.Value;

	protected override bool SuppressFailures => false;

	public async Task<TwoFactorChallenge> CreateOrGetAsync(
		TwoFactorChallenge challenge,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(challenge);
		cancellationToken.ThrowIfCancellationRequested();

		var modelKey = ComposeChallengeKey(challenge.Id);
		var lifetimeMilliseconds = checked((long)Math.Ceiling(options.ChallengeLifetime.TotalMilliseconds));
		RedisResult result = await database.ScriptEvaluateAsync(
			CreateOrGetScript,
			[modelKey, ComposeAliasesKey(modelKey), ComposeActiveAliasKey(challenge)],
			[JsonSerializer.Serialize(challenge, jsonSerializerOptions), lifetimeMilliseconds]);

		return JsonSerializer.Deserialize<TwoFactorChallenge>(result.ToString(), jsonSerializerOptions)
			?? throw new TwoFactorAuthenticationChallengeUnavailableException();
	}

	public Task<TwoFactorChallenge?> FindAsync(
		TwoFactorChallengeId challengeId,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeChallengeKey(challengeId), cancellationToken);
	}

	public async Task<TwoFactorChallenge?> TryBeginVerificationAsync(
		TwoFactorChallengeId challengeId,
		SessionId sessionId,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		RedisResult result = await database.ScriptEvaluateAsync(
			BeginVerificationScript,
			[ComposeChallengeKey(challengeId)],
			[sessionId.Value.ToString("D"), correlationId.Value]);
		return DeserializeNullable(result);
	}

	public async Task<TwoFactorChallenge?> CompleteVerificationAsync(
		TwoFactorChallengeId challengeId,
		bool succeeded,
		DateTimeOffset completedAt,
		CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		RedisResult result = await database.ScriptEvaluateAsync(
			CompleteVerificationScript,
			[ComposeChallengeKey(challengeId)],
			[succeeded ? "1" : "0", completedAt.ToString("O", CultureInfo.InvariantCulture)]);
		return DeserializeNullable(result);
	}

	public async Task<bool> ReleaseVerificationAsync(
		TwoFactorChallengeId challengeId,
		CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		RedisResult result = await database.ScriptEvaluateAsync(
			ReleaseVerificationScript,
			[ComposeChallengeKey(challengeId)],
			[]);
		return (long)result == 1;
	}

	public async Task<bool> ConsumeAsync(
		TwoFactorChallengeId challengeId,
		SessionId sessionId,
		TwoFactorAuthenticationPurpose purpose,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		var modelKey = ComposeChallengeKey(challengeId);
		RedisResult result = await database.ScriptEvaluateAsync(
			ConsumeScript,
			[modelKey, ComposeAliasesKey(modelKey)],
			[
				sessionId.Value.ToString("D"),
				((int)purpose).ToString(CultureInfo.InvariantCulture),
				correlationId.Value
			]);
		return (long)result == 1;
	}

	private TwoFactorChallenge? DeserializeNullable(RedisResult result)
	{
		return result.IsNull
			? null
			: JsonSerializer.Deserialize<TwoFactorChallenge>(result.ToString(), jsonSerializerOptions);
	}

	private string ComposeChallengeKey(TwoFactorChallengeId challengeId)
	{
		return ComposeKey($"two-factor-authentication:challenges:{challengeId.Value:D}");
	}

	private string ComposeActiveAliasKey(TwoFactorChallenge challenge)
	{
		return ComposeKey(
			$"two-factor-authentication:active:{challenge.SessionId.Value:D}:{(int)challenge.Purpose}");
	}
}
