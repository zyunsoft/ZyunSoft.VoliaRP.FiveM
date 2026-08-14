using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication.Persistence;

/// <summary>Repository 2FA challenge поверх Redis-сховища.</summary>
internal sealed class TwoFactorAuthenticationPersistence(TwoFactorAuthenticationCache cache)
	: ITwoFactorAuthenticationRepository
{
	public Task<TwoFactorChallenge> CreateOrGetAsync(
		TwoFactorChallenge challenge,
		CancellationToken cancellationToken = default)
	{
		return cache.CreateOrGetAsync(challenge, cancellationToken);
	}

	public Task<TwoFactorChallenge?> FindAsync(
		TwoFactorChallengeId challengeId,
		CancellationToken cancellationToken = default)
	{
		return cache.FindAsync(challengeId, cancellationToken);
	}

	public Task<TwoFactorChallenge?> TryBeginVerificationAsync(
		TwoFactorChallengeId challengeId,
		SessionId sessionId,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default)
	{
		return cache.TryBeginVerificationAsync(challengeId, sessionId, correlationId, cancellationToken);
	}

	public Task<TwoFactorChallenge?> CompleteVerificationAsync(
		TwoFactorChallengeId challengeId,
		bool succeeded,
		DateTimeOffset completedAt,
		CancellationToken cancellationToken = default)
	{
		return cache.CompleteVerificationAsync(challengeId, succeeded, completedAt, cancellationToken);
	}

	public Task<bool> ReleaseVerificationAsync(
		TwoFactorChallengeId challengeId,
		CancellationToken cancellationToken = default)
	{
		return cache.ReleaseVerificationAsync(challengeId, cancellationToken);
	}

	public Task<bool> ConsumeAsync(
		TwoFactorChallengeId challengeId,
		SessionId sessionId,
		TwoFactorAuthenticationPurpose purpose,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default)
	{
		return cache.ConsumeAsync(challengeId, sessionId, purpose, correlationId, cancellationToken);
	}
}
