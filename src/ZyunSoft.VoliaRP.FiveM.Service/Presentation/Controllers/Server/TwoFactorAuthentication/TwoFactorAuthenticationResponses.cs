using ZyunSoft.VoliaRP.FiveM.Service.Workflows.TwoFactorAuthentication;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.TwoFactorAuthentication;

public sealed class TwoFactorAuthenticationRequirementResponse
{
	public required string Status { get; init; }
	public Guid? ChallengeId { get; init; }
	public string? CorrelationId { get; init; }
	public int? RemainingAttempts { get; init; }
	public DateTimeOffset? ExpiresAt { get; init; }

	public static TwoFactorAuthenticationRequirementResponse FromResult(TwoFactorAuthenticationRequirement result)
	{
		ArgumentNullException.ThrowIfNull(result);
		return new TwoFactorAuthenticationRequirementResponse
		{
			Status = result.Status.ToString().ToLowerInvariant(),
			ChallengeId = result.Challenge?.Id.Value,
			CorrelationId = result.Challenge?.CorrelationId.Value,
			RemainingAttempts = result.Challenge is null
				? null
				: Math.Max(0, result.Challenge.MaximumAttempts - result.Challenge.AttemptCount),
			ExpiresAt = result.Challenge?.ExpiresAt
		};
	}
}

public sealed class TwoFactorAuthenticationVerificationResponse
{
	public required string Status { get; init; }
	public required Guid ChallengeId { get; init; }
	public required int RemainingAttempts { get; init; }
	public required DateTimeOffset ExpiresAt { get; init; }

	public static TwoFactorAuthenticationVerificationResponse FromResult(TwoFactorAuthenticationVerification result)
	{
		ArgumentNullException.ThrowIfNull(result);
		return new TwoFactorAuthenticationVerificationResponse
		{
			Status = result.Status.ToString().ToLowerInvariant(),
			ChallengeId = result.ChallengeId.Value,
			RemainingAttempts = result.RemainingAttempts,
			ExpiresAt = result.ExpiresAt
		};
	}
}
