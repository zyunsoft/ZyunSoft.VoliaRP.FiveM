using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence;

/// <summary>Redis-кеш активних сесій.</summary>
internal sealed class SessionCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IDataProtectionProvider dataProtectionProvider)
{
	private static readonly TimeSpan SessionLifetime = TimeSpan.FromMinutes(30);
	private readonly IDatabase database = connectionMultiplexer.GetDatabase();
	private readonly JsonSerializerOptions jsonSerializerOptions = jsonSerializerOptions;
	private readonly CacheOptions cacheOptions = cacheOptions.Value;
	private readonly IDataProtector identitySecretProtector = dataProtectionProvider.CreateProtector("VoliaRP.Sessions.IdentitySecret.v1");

	public async Task<Session> SaveAsync(Session session, SessionCredentialsDto identitySession, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(session);
		ArgumentNullException.ThrowIfNull(identitySession);
		cancellationToken.ThrowIfCancellationRequested();
		SessionEntry entry = SessionEntry.Create(session, identitySession, identitySecretProtector);
		_ = await database.StringSetAsync(ComposeKey(session.Target, session.Id), JsonSerializer.Serialize(entry, jsonSerializerOptions), SessionLifetime);
		_ = await database.StringSetAsync(ComposeIdentityKey(session.Target, identitySession.Id), session.Id.ToString("D"), SessionLifetime);
		return session;
	}

	public async Task<SessionEntry?> FindAsync(SessionTarget target, Guid sessionId, CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		RedisValue value = await database.StringGetAsync(ComposeKey(target, sessionId));
		return value.IsNullOrEmpty ? null : JsonSerializer.Deserialize<SessionEntry>(value.ToString(), jsonSerializerOptions);
	}

	public async Task<bool> RemoveAsync(SessionTarget target, Guid sessionId, CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		SessionEntry? entry = await FindAsync(target, sessionId, cancellationToken);
		var removed = await database.KeyDeleteAsync(ComposeKey(target, sessionId));
		if (entry is not null)
		{
			_ = await database.KeyDeleteAsync(ComposeIdentityKey(target, entry.IdentitySessionId));
		}

		return removed;
	}

	public async Task<SessionEntry?> FindByIdentitySessionIdAsync(SessionTarget target, Guid identitySessionId, CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		RedisValue value = await database.StringGetAsync(ComposeIdentityKey(target, identitySessionId));
		return value.IsNullOrEmpty || !Guid.TryParse(value.ToString(), out Guid sessionId)
			? null
			: await FindAsync(target, sessionId, cancellationToken);
	}

	public async Task<SessionCredentialsDto?> FindIdentityCredentialsAsync(SessionTarget target, Guid sessionId, string secret, CancellationToken cancellationToken = default)
	{
		SessionEntry? entry = await FindAsync(target, sessionId, cancellationToken);
		return entry is null || !entry.IsSecretValid(secret) ? null : entry.GetIdentityCredentials(identitySecretProtector);
	}

	public async Task SaveRefreshAsync(SessionEntry entry, CancellationToken cancellationToken = default)
	{
		cancellationToken.ThrowIfCancellationRequested();
		_ = await database.StringSetAsync(ComposeKey(entry.Target, entry.Id), JsonSerializer.Serialize(entry, jsonSerializerOptions), SessionLifetime);
	}

	private string ComposeKey(SessionTarget target, Guid sessionId)
	{
		return cacheOptions.ComposeKey($"sessions:{target.ToString().ToLowerInvariant()}:{sessionId:D}");
	}

	private string ComposeIdentityKey(SessionTarget target, Guid identitySessionId)
	{
		return cacheOptions.ComposeKey($"sessions:identity:{target.ToString().ToLowerInvariant()}:{identitySessionId:D}");
	}

	internal sealed record SessionEntry(
		Guid Id, Guid ExternalUserId, long UserId, SessionTarget Target, SessionStatus Status,
		DateTimeOffset CreatedAt, DateTimeOffset LastValidatedAt, DateTimeOffset ExpiresAt,
		string SecretHash, Guid IdentitySessionId, string ProtectedIdentitySessionSecret)
	{
		public static SessionEntry Create(Session session, SessionCredentialsDto identitySession, IDataProtector protector)
		{
			return new(
			session.Id, session.ExternalUserId, session.UserId, session.Target, session.Status,
			session.CreatedAt, session.LastValidatedAt, session.ExpiresAt,
			HashSecret(session.Secret), identitySession.Id, protector.Protect(identitySession.Secret));
		}

		public Session ToSession(string secret)
		{
			return new(Id, secret, ExternalUserId, UserId, Target, Status, CreatedAt, LastValidatedAt, ExpiresAt);
		}

		public bool IsSecretValid(string secret)
		{
			return CryptographicOperations.FixedTimeEquals(
			Convert.FromBase64String(HashSecret(secret)), Convert.FromBase64String(SecretHash));
		}

		public SessionCredentialsDto GetIdentityCredentials(IDataProtector protector)
		{
			return new SessionCredentialsDto(IdentitySessionId, protector.Unprotect(ProtectedIdentitySessionSecret));
		}

		private static string HashSecret(string secret)
		{
			return Convert.ToBase64String(SHA256.HashData(Encoding.UTF8.GetBytes(secret)));
		}
	}
}
