using Microsoft.Extensions.Options;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

using IdentityTwoFactorAuthenticationCodeInvalidException = ZyunSoft.Identity.ApiClient.Exceptions.TwoFactorAuthenticationCodeInvalidException;
using IdentityTwoFactorAuthenticationNotEnabledException = ZyunSoft.Identity.ApiClient.Exceptions.TwoFactorAuthenticationNotEnabledException;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.TwoFactorAuthentication;

/// <summary>Координує універсальну додаткову перевірку активної сесії через Identity.</summary>
public sealed class TwoFactorAuthenticationWorkflow(
	IdentityClient identityClient,
	ISessionRepository sessionRepository,
	ITwoFactorAuthenticationRepository twoFactorAuthenticationRepository,
	IOptions<TwoFactorAuthenticationOptions> twoFactorAuthenticationOptions)
{
	private readonly TwoFactorAuthenticationOptions options = twoFactorAuthenticationOptions.Value;

	public async Task<TwoFactorAuthenticationRequirement> RequestAsync(
		SessionTarget target,
		SessionId sessionId,
		string sessionSecret,
		TwoFactorAuthenticationPurpose purpose,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default)
	{
		(Session session, SessionCredentialsDto identityCredentials) = await GetSessionsAsync(
			target,
			sessionId,
			sessionSecret,
			cancellationToken);

		var isEnabled = await identityClient.IsSessionTwoFactorAuthenticationEnabledAsync(
			identityCredentials,
			cancellationToken);
		if (!isEnabled)
		{
			return new TwoFactorAuthenticationRequirement(
				TwoFactorAuthenticationRequirementStatus.NotRequired,
				Challenge: null);
		}

		TwoFactorChallenge challenge = await twoFactorAuthenticationRepository.CreateOrGetAsync(
			TwoFactorChallenge.Create(
				session,
				purpose,
				correlationId,
				options.MaximumAttempts,
				options.ChallengeLifetime),
			cancellationToken);

		TwoFactorAuthenticationRequirementStatus status = challenge.Status switch
		{
			TwoFactorChallengeStatus.Verified => TwoFactorAuthenticationRequirementStatus.Verified,
			TwoFactorChallengeStatus.Locked => TwoFactorAuthenticationRequirementStatus.Locked,
			TwoFactorChallengeStatus.Pending or TwoFactorChallengeStatus.Verifying =>
				TwoFactorAuthenticationRequirementStatus.Required,
			TwoFactorChallengeStatus.Consumed => throw new TwoFactorAuthenticationChallengeUnavailableException(),
			_ => TwoFactorAuthenticationRequirementStatus.Required
		};
		return new TwoFactorAuthenticationRequirement(status, challenge);
	}

	public async Task<TwoFactorAuthenticationVerification> VerifyAsync(
		SessionTarget target,
		SessionId sessionId,
		string sessionSecret,
		TwoFactorChallengeId challengeId,
		CorrelationId correlationId,
		string code,
		CancellationToken cancellationToken = default)
	{
		if (string.IsNullOrWhiteSpace(code))
		{
			throw new TwoFactorAuthenticationCodeInvalidException();
		}

		(_, SessionCredentialsDto identityCredentials) = await GetSessionsAsync(
			target,
			sessionId,
			sessionSecret,
			cancellationToken);
		TwoFactorChallenge? challenge = await twoFactorAuthenticationRepository.TryBeginVerificationAsync(
			challengeId,
			sessionId,
			correlationId,
			cancellationToken);
		if (challenge is null)
		{
			TwoFactorChallenge? current = await twoFactorAuthenticationRepository.FindAsync(challengeId, cancellationToken);
			if (current?.Status == TwoFactorChallengeStatus.Verified &&
				current.SessionId == sessionId &&
				current.CorrelationId == correlationId)
			{
				return ToVerification(current, TwoFactorAuthenticationVerificationStatus.Verified);
			}

			if (current?.Status == TwoFactorChallengeStatus.Locked)
			{
				return ToVerification(current, TwoFactorAuthenticationVerificationStatus.Locked);
			}

			throw new TwoFactorAuthenticationChallengeUnavailableException();
		}

		try
		{
			await identityClient.VerifySessionTwoFactorAuthenticationAsync(identityCredentials, code.Trim(), cancellationToken);
			TwoFactorChallenge verified = await twoFactorAuthenticationRepository.CompleteVerificationAsync(
				challengeId,
				succeeded: true,
				DateTimeOffset.UtcNow,
				cancellationToken) ?? throw new TwoFactorAuthenticationChallengeUnavailableException();
			return ToVerification(verified, TwoFactorAuthenticationVerificationStatus.Verified);
		}
		catch (IdentityTwoFactorAuthenticationCodeInvalidException)
		{
			TwoFactorChallenge failed = await twoFactorAuthenticationRepository.CompleteVerificationAsync(
				challengeId,
				succeeded: false,
				DateTimeOffset.UtcNow,
				cancellationToken) ?? throw new TwoFactorAuthenticationChallengeUnavailableException();
			TwoFactorAuthenticationVerificationStatus status = failed.Status == TwoFactorChallengeStatus.Locked
				? TwoFactorAuthenticationVerificationStatus.Locked
				: TwoFactorAuthenticationVerificationStatus.InvalidCode;
			return ToVerification(failed, status);
		}
		catch (IdentityTwoFactorAuthenticationNotEnabledException)
		{
			TwoFactorChallenge verified = await twoFactorAuthenticationRepository.CompleteVerificationAsync(
				challengeId,
				succeeded: true,
				DateTimeOffset.UtcNow,
				cancellationToken) ?? throw new TwoFactorAuthenticationChallengeUnavailableException();
			return ToVerification(verified, TwoFactorAuthenticationVerificationStatus.Verified);
		}
		catch
		{
			_ = await twoFactorAuthenticationRepository.ReleaseVerificationAsync(challengeId, CancellationToken.None);
			throw;
		}
	}

	public async Task ConsumeAsync(
		SessionTarget target,
		SessionId sessionId,
		string sessionSecret,
		TwoFactorChallengeId challengeId,
		TwoFactorAuthenticationPurpose purpose,
		CorrelationId correlationId,
		CancellationToken cancellationToken = default)
	{
		_ = await GetSessionsAsync(target, sessionId, sessionSecret, cancellationToken);
		var consumed = await twoFactorAuthenticationRepository.ConsumeAsync(
			challengeId,
			sessionId,
			purpose,
			correlationId,
			cancellationToken);
		if (!consumed)
		{
			throw new TwoFactorAuthenticationChallengeUnavailableException();
		}
	}

	private async Task<(Session Session, SessionCredentialsDto IdentityCredentials)> GetSessionsAsync(
		SessionTarget target,
		SessionId sessionId,
		string sessionSecret,
		CancellationToken cancellationToken)
	{
		Session session = await sessionRepository.FindAsync(target, sessionId, sessionSecret, cancellationToken)
			?? throw new TwoFactorAuthenticationSessionInvalidException();
		SessionCredentialsDto identityCredentials = await sessionRepository.FindIdentityCredentialsAsync(
			target,
			sessionId,
			sessionSecret,
			cancellationToken) ?? throw new TwoFactorAuthenticationSessionInvalidException();
		return (session, identityCredentials);
	}

	private static TwoFactorAuthenticationVerification ToVerification(
		TwoFactorChallenge challenge,
		TwoFactorAuthenticationVerificationStatus status)
	{
		return new TwoFactorAuthenticationVerification(
			status,
			challenge.Id,
			Math.Max(0, challenge.MaximumAttempts - challenge.AttemptCount),
			challenge.ExpiresAt);
	}
}

public enum TwoFactorAuthenticationRequirementStatus
{
	NotRequired,
	Required,
	Verified,
	Locked
}

public sealed record TwoFactorAuthenticationRequirement(
	TwoFactorAuthenticationRequirementStatus Status,
	TwoFactorChallenge? Challenge);

public enum TwoFactorAuthenticationVerificationStatus
{
	Verified,
	InvalidCode,
	Locked
}

public sealed record TwoFactorAuthenticationVerification(
	TwoFactorAuthenticationVerificationStatus Status,
	TwoFactorChallengeId ChallengeId,
	int RemainingAttempts,
	DateTimeOffset ExpiresAt);
