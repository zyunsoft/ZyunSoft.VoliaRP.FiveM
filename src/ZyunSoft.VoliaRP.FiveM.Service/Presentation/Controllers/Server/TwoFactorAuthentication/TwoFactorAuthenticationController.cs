using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.TwoFactorAuthentication;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.TwoFactorAuthentication;

[Route("api/server/two-factor-authentication/challenges")]
public sealed class TwoFactorAuthenticationController(
	TwoFactorAuthenticationWorkflow twoFactorAuthenticationWorkflow) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<TwoFactorAuthenticationRequirementResponse>> CreateAsync(
		[FromBody] CreateTwoFactorAuthenticationChallengeRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		try
		{
			TwoFactorAuthenticationRequirement result = await twoFactorAuthenticationWorkflow.RequestAsync(
				SessionTarget.Server,
				new SessionId(request.SessionId),
				request.SessionSecret,
				request.Purpose,
				new CorrelationId(request.CorrelationId),
				cancellationToken);
			return Ok(TwoFactorAuthenticationRequirementResponse.FromResult(result));
		}
		catch (TwoFactorAuthenticationSessionInvalidException)
		{
			return Unauthorized();
		}
	}

	[HttpPost("{challengeId:guid}/verify")]
	public async Task<ActionResult<TwoFactorAuthenticationVerificationResponse>> VerifyAsync(
		Guid challengeId,
		[FromBody] VerifyTwoFactorAuthenticationChallengeRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		try
		{
			TwoFactorAuthenticationVerification result = await twoFactorAuthenticationWorkflow.VerifyAsync(
				SessionTarget.Server,
				new SessionId(request.SessionId),
				request.SessionSecret,
				new TwoFactorChallengeId(challengeId),
				new CorrelationId(request.CorrelationId),
				request.Code,
				cancellationToken);
			return Ok(TwoFactorAuthenticationVerificationResponse.FromResult(result));
		}
		catch (TwoFactorAuthenticationSessionInvalidException)
		{
			return Unauthorized();
		}
		catch (TwoFactorAuthenticationChallengeUnavailableException)
		{
			return Conflict();
		}
	}

	[HttpPost("{challengeId:guid}/consume")]
	public async Task<IActionResult> ConsumeAsync(
		Guid challengeId,
		[FromBody] ConsumeTwoFactorAuthenticationChallengeRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);
		try
		{
			await twoFactorAuthenticationWorkflow.ConsumeAsync(
				SessionTarget.Server,
				new SessionId(request.SessionId),
				request.SessionSecret,
				new TwoFactorChallengeId(challengeId),
				request.Purpose,
				new CorrelationId(request.CorrelationId),
				cancellationToken);
			return NoContent();
		}
		catch (TwoFactorAuthenticationSessionInvalidException)
		{
			return Unauthorized();
		}
		catch (TwoFactorAuthenticationChallengeUnavailableException)
		{
			return Conflict();
		}
	}
}
