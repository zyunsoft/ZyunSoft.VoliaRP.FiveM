using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence;

/// <summary>Repository активних сесій поверх Redis-сховища.</summary>
internal sealed class SessionPersistence(
	SessionCache cache,
	SessionRecoveryTokenProtector recoveryTokenProtector) : ISessionRepository
{
	public async Task<Session> SaveAsync(
		SessionTarget target,
		IdentityUserId identityUserId,
		UserId userId,
		SessionCredentialsDto identitySession,
		CancellationToken cancellationToken = default)
	{
		ValidateTarget(target);
		if (identityUserId.Value == Guid.Empty)
		{
			throw new SessionIdentityUserIdRequiredException();
		}

		if (userId.Value <= 0)
		{
			throw new SessionUserIdRequiredException();
		}

		if (identitySession is null
			|| identitySession.Id == Guid.Empty
			|| string.IsNullOrWhiteSpace(identitySession.Secret))
		{
			throw new SessionIdentityCredentialsRequiredException();
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		Session sessionWithoutSecret = new(
			new SessionId(Guid.NewGuid()),
			string.Empty,
			identityUserId,
			userId,
			target,
			SessionStatus.Active,
			now,
			now,
			now.Add(SessionCache.SessionLifetime));
		Session session = sessionWithoutSecret with
		{
			Secret = recoveryTokenProtector.Protect(sessionWithoutSecret, identitySession)
		};
		return await cache.SaveAsync(session, identitySession, cancellationToken);
	}

	public async Task<Session?> FindAsync(SessionTarget target, SessionId sessionId, string secret, CancellationToken cancellationToken = default)
	{
		Validate(target, sessionId, secret);
		SessionCache.SessionEntry? entry = await cache.FindAsync(target, sessionId, cancellationToken);
		return entry is null || entry.Status != SessionStatus.Active || entry.ExpiresAt <= DateTimeOffset.UtcNow || !entry.IsSecretValid(secret) ? null : entry.ToSession(secret);
	}

	public Task<SessionRecovery?> RecoverAsync(
		SessionTarget target,
		SessionId sessionId,
		string secret,
		CancellationToken cancellationToken = default)
	{
		Validate(target, sessionId, secret);
		cancellationToken.ThrowIfCancellationRequested();
		return Task.FromResult(recoveryTokenProtector.Unprotect(target, sessionId, secret));
	}

	public async Task<Session> RestoreAsync(
		SessionRecovery recovery,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(recovery);
		return await cache.SaveAsync(recovery.Session, recovery.IdentityCredentials, cancellationToken);
	}

	public async Task<SessionCredentialsDto?> FindIdentityCredentialsAsync(SessionTarget target, SessionId sessionId, string secret, CancellationToken cancellationToken = default)
	{
		return await cache.FindIdentityCredentialsAsync(target, sessionId, secret, cancellationToken);
	}

	public async Task<Session?> RefreshAsync(SessionTarget target, SessionId sessionId, string secret, CancellationToken cancellationToken = default)
	{
		Validate(target, sessionId, secret);
		SessionCache.SessionEntry? entry = await cache.FindAsync(target, sessionId, cancellationToken);
		if (entry is null || entry.Status != SessionStatus.Active || !entry.IsSecretValid(secret))
		{
			return null;
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		Session refreshed = entry.ToSession(secret) with
		{
			LastValidatedAt = now,
			ExpiresAt = now.Add(SessionCache.SessionLifetime)
		};
		await cache.SaveRefreshAsync(entry with { LastValidatedAt = refreshed.LastValidatedAt, ExpiresAt = refreshed.ExpiresAt }, cancellationToken);
		return refreshed;
	}

	public Task<bool> RevokeAsync(SessionTarget target, SessionId sessionId, CancellationToken cancellationToken = default)
	{
		ValidateTarget(target);
		if (sessionId.Value == Guid.Empty)
		{
			throw new SessionIdRequiredException();
		}

		return cache.RemoveAsync(target, sessionId, cancellationToken);
	}

	public async Task<IReadOnlyList<Session>> RevokeByIdentitySessionIdAsync(
		IdentitySessionId identitySessionId,
		CancellationToken cancellationToken = default)
	{
		if (identitySessionId.Value == Guid.Empty)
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

	private static void Validate(SessionTarget target, SessionId sessionId, string secret)
	{
		ValidateTarget(target);
		if (sessionId.Value == Guid.Empty)
		{
			throw new SessionIdRequiredException();
		}

		if (string.IsNullOrWhiteSpace(secret))
		{
			throw new SessionSecretRequiredException();
		}
	}
}
