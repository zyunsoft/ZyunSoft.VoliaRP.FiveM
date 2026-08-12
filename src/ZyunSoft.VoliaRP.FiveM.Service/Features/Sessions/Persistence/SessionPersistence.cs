using System.Security.Cryptography;

using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence;

/// <summary>Repository активних сесій поверх SessionCache.</summary>
internal sealed class SessionPersistence(SessionCache cache) : ISessionRepository
{
	public async Task<Session> SaveAsync(SessionTarget target, Guid externalUserId, long userId, SessionCredentialsDto identitySession, CancellationToken cancellationToken = default)
	{
		ValidateTarget(target);
		if (externalUserId == Guid.Empty)
		{
			throw new SessionExternalUserIdRequiredException();
		}

		if (userId <= 0)
		{
			throw new SessionUserIdRequiredException();
		}

		if (identitySession is null)
		{
			throw new SessionIdentityCredentialsRequiredException();
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		Session session = new(Guid.NewGuid(), Convert.ToBase64String(RandomNumberGenerator.GetBytes(32)), externalUserId, userId, target, SessionStatus.Active, now, now, now.AddMinutes(30));
		return await cache.SaveAsync(session, identitySession, cancellationToken);
	}

	public async Task<Session?> FindAsync(SessionTarget target, Guid sessionId, string secret, CancellationToken cancellationToken = default)
	{
		Validate(target, sessionId, secret);
		SessionCache.SessionEntry? entry = await cache.FindAsync(target, sessionId, cancellationToken);
		return entry is null || entry.Status != SessionStatus.Active || entry.ExpiresAt <= DateTimeOffset.UtcNow || !entry.IsSecretValid(secret) ? null : entry.ToSession(secret);
	}

	public async Task<SessionCredentialsDto?> FindIdentityCredentialsAsync(SessionTarget target, Guid sessionId, string secret, CancellationToken cancellationToken = default)
	{
		return await cache.FindIdentityCredentialsAsync(target, sessionId, secret, cancellationToken);
	}

	public async Task<Session?> RefreshAsync(SessionTarget target, Guid sessionId, string secret, CancellationToken cancellationToken = default)
	{
		Validate(target, sessionId, secret);
		SessionCache.SessionEntry? entry = await cache.FindAsync(target, sessionId, cancellationToken);
		if (entry is null || entry.Status != SessionStatus.Active || !entry.IsSecretValid(secret))
		{
			return null;
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		Session refreshed = entry.ToSession(secret) with { LastValidatedAt = now, ExpiresAt = now.AddMinutes(30) };
		await cache.SaveRefreshAsync(entry with { LastValidatedAt = refreshed.LastValidatedAt, ExpiresAt = refreshed.ExpiresAt }, cancellationToken);
		return refreshed;
	}

	public Task<bool> RevokeAsync(SessionTarget target, Guid sessionId, CancellationToken cancellationToken = default)
	{
		ValidateTarget(target);
		if (sessionId == Guid.Empty)
		{
			throw new SessionIdRequiredException();
		}

		return cache.RemoveAsync(target, sessionId, cancellationToken);
	}

	public async Task<IReadOnlyList<Session>> RevokeByIdentitySessionIdAsync(Guid identitySessionId, CancellationToken cancellationToken = default)
	{
		if (identitySessionId == Guid.Empty)
		{
			throw new SessionIdRequiredException();
		}

		List<Session> revoked = [];
		foreach (SessionTarget target in Enum.GetValues<SessionTarget>())
		{
			SessionCache.SessionEntry? entry = await cache.FindByIdentitySessionIdAsync(target, identitySessionId, cancellationToken);
			if (entry is null)
			{
				continue;
			}

			Session session = entry.ToSession(string.Empty);
			if (await cache.RemoveAsync(target, session.Id, cancellationToken))
			{
				revoked.Add(session);
			}
		}

		return revoked;
	}

	private static void ValidateTarget(SessionTarget target)
	{
		if (!Enum.IsDefined(target))
		{
			throw new SessionTargetInvalidException();
		}
	}

	private static void Validate(SessionTarget target, Guid sessionId, string secret)
	{
		ValidateTarget(target);
		if (sessionId == Guid.Empty)
		{
			throw new SessionIdRequiredException();
		}

		if (string.IsNullOrWhiteSpace(secret))
		{
			throw new SessionSecretRequiredException();
		}
	}
}
