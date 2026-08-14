using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

/// <summary>Короткочасне одноразове підтвердження критичної операції.</summary>
public sealed record TwoFactorChallenge(
	TwoFactorChallengeId Id,
	SessionId SessionId,
	IdentityUserId IdentityUserId,
	UserId UserId,
	SessionTarget Target,
	TwoFactorAuthenticationPurpose Purpose,
	CorrelationId CorrelationId,
	TwoFactorChallengeStatus Status,
	int AttemptCount,
	int MaximumAttempts,
	DateTimeOffset CreatedAt,
	DateTimeOffset ExpiresAt,
	DateTimeOffset? VerifiedAt)
{
	/// <summary>Створює новий challenge.</summary>
	public static TwoFactorChallenge Create(
		Session session,
		TwoFactorAuthenticationPurpose purpose,
		CorrelationId correlationId,
		int maximumAttempts,
		TimeSpan lifetime)
	{
		ArgumentNullException.ThrowIfNull(session);
		if (!Enum.IsDefined(purpose))
		{
			throw new TwoFactorAuthenticationPurposeInvalidException();
		}

		if (maximumAttempts <= 0)
		{
			throw new TwoFactorAuthenticationMaximumAttemptsInvalidException();
		}

		if (lifetime <= TimeSpan.Zero)
		{
			throw new TwoFactorAuthenticationLifetimeInvalidException();
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new TwoFactorChallenge(
			new TwoFactorChallengeId(Guid.NewGuid()),
			session.Id,
			session.IdentityUserId,
			session.UserId,
			session.Target,
			purpose,
			correlationId,
			TwoFactorChallengeStatus.Pending,
			AttemptCount: 0,
			maximumAttempts,
			now,
			now.Add(lifetime),
			VerifiedAt: null);
	}
}
