using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

public interface ITwoFactorAuthenticationRepository
{
	Task<TwoFactorChallenge> CreateOrGetAsync(
		TwoFactorChallenge challenge,
		CancellationToken cancellationToken = default);

	Task<TwoFactorChallenge?> FindAsync(
		TwoFactorChallengeId challengeId,
		CancellationToken cancellationToken = default);

	Task<TwoFactorChallenge?> TryBeginVerificationAsync(
		TwoFactorChallengeId challengeId,
		SessionId sessionId,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default);

	Task<TwoFactorChallenge?> CompleteVerificationAsync(
		TwoFactorChallengeId challengeId,
		bool succeeded,
		DateTimeOffset completedAt,
		CancellationToken cancellationToken = default);

	Task<bool> ReleaseVerificationAsync(
		TwoFactorChallengeId challengeId,
		CancellationToken cancellationToken = default);

	Task<bool> ConsumeAsync(
		TwoFactorChallengeId challengeId,
		SessionId sessionId,
		TwoFactorAuthenticationPurpose purpose,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default);
}
