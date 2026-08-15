using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence;

/// <summary>Redis-сховище активних сесій із універсальними alias-ключами.</summary>
internal sealed class SessionCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions,
	IDataProtectionProvider dataProtectionProvider)
	: RedisCache<SessionCache.SessionEntry>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	internal static readonly TimeSpan SessionLifetime = TimeSpan.FromMinutes(30);
	private readonly IDataProtector identitySecretProtector = dataProtectionProvider.CreateProtector("VoliaRP.Sessions.IdentitySecret.v1");

	// Активні сесії зберігаються лише в Redis: помилку не можна маскувати як cache miss.
	protected override bool SuppressFailures => false;

	public async Task<Session> SaveAsync(Session session, SessionCredentialsDto identitySession, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(session);
		ArgumentNullException.ThrowIfNull(identitySession);
		cancellationToken.ThrowIfCancellationRequested();
		SessionEntry entry = SessionEntry.Create(session, identitySession, identitySecretProtector);
		await StoreAsync(
			ComposeSessionKey(session.Target, session.Id),
			entry,
			[ComposeIdentitySessionKey(session.Target, new IdentitySessionId(identitySession.Id))],
			SessionLifetime,
			cancellationToken);
		return session;
	}

	public async Task<SessionEntry?> FindAsync(SessionTarget target, SessionId sessionId, CancellationToken cancellationToken = default)
	{
		return await GetAsync(ComposeSessionKey(target, sessionId), cancellationToken);
	}

	public async Task<bool> RemoveAsync(SessionTarget target, SessionId sessionId, CancellationToken cancellationToken = default)
	{
		return await RemoveModelAsync(ComposeSessionKey(target, sessionId), cancellationToken);
	}

	public async Task<SessionEntry?> FindByIdentitySessionIdAsync(
		SessionTarget target,
		IdentitySessionId identitySessionId,
		CancellationToken cancellationToken = default)
	{
		return await GetByAliasAsync(ComposeIdentitySessionKey(target, identitySessionId), cancellationToken);
	}

	public async Task<SessionCredentialsDto?> FindIdentityCredentialsAsync(
		SessionTarget target,
		SessionId sessionId,
		string secret,
		CancellationToken cancellationToken = default)
	{
		SessionEntry? entry = await FindAsync(target, sessionId, cancellationToken);
		return entry is null || !entry.IsSecretValid(secret) ? null : entry.GetIdentityCredentials(identitySecretProtector);
	}

	public async Task SaveRefreshAsync(SessionEntry entry, CancellationToken cancellationToken = default)
	{
		await StoreAsync(
			ComposeSessionKey(entry.Target, entry.Id),
			entry,
			[ComposeIdentitySessionKey(entry.Target, entry.IdentitySessionId)],
			SessionLifetime,
			cancellationToken);
	}

	private string ComposeSessionKey(SessionTarget target, SessionId sessionId)
	{
		return ComposeKey($"sessions:{target.ToString().ToLowerInvariant()}:{sessionId.Value:D}");
	}

	private string ComposeIdentitySessionKey(SessionTarget target, IdentitySessionId identitySessionId)
	{
		return ComposeKey($"sessions:identity:{target.ToString().ToLowerInvariant()}:{identitySessionId.Value:D}");
	}

	internal sealed record SessionEntry(
		SessionId Id, [property: JsonPropertyName("identityUserId")] IdentityUserId IdentityUserId,
		UserId UserId, SessionTarget Target, SessionStatus Status,
		DateTimeOffset CreatedAt, DateTimeOffset LastValidatedAt, DateTimeOffset ExpiresAt,
		string SecretHash, IdentitySessionId IdentitySessionId, string ProtectedIdentitySessionSecret)
	{
		public static SessionEntry Create(Session session, SessionCredentialsDto identitySession, IDataProtector protector)
		{
			return new(
			session.Id, session.IdentityUserId, session.UserId, session.Target, session.Status,
			session.CreatedAt, session.LastValidatedAt, session.ExpiresAt,
			HashSecret(session.Secret), new IdentitySessionId(identitySession.Id), protector.Protect(identitySession.Secret));
		}

		public Session ToSession(string secret)
		{
			return new(Id, secret, IdentityUserId, UserId, Target, Status, CreatedAt, LastValidatedAt, ExpiresAt);
		}

		public bool IsSecretValid(string secret)
		{
			try
			{
				return CryptographicOperations.FixedTimeEquals(
					Convert.FromBase64String(HashSecret(secret)), Convert.FromBase64String(SecretHash));
			}
			catch (FormatException)
			{
				return false;
			}
		}

		public SessionCredentialsDto GetIdentityCredentials(IDataProtector protector)
		{
			return new SessionCredentialsDto(IdentitySessionId.Value, protector.Unprotect(ProtectedIdentitySessionSecret));
		}

		private static string HashSecret(string secret)
		{
			return Convert.ToBase64String(SHA256.HashData(Encoding.UTF8.GetBytes(secret)));
		}
	}
}
