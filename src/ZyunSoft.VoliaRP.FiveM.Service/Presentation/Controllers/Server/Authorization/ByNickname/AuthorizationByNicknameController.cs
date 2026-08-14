using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.ByNickname;

[Route("api/server/authorization/nickname")]
public sealed class AuthorizationByNicknameController(
	StartAuthorizationWorkflow startAuthorizationWorkflow) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<IdentityFlowResponse>> StartAsync(
		[FromBody] AuthorizationByNicknameRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IdentityFlowStartResult result;
		try
		{
			result = await startAuthorizationWorkflow.ExecuteAsync(
				AuthFlowTarget.Server,
				new AuthorizationByNicknameCommand(
					request.Nickname,
					new SocialClubId(request.SocialClubId),
					request.DiscordId is null ? null : new DiscordId(request.DiscordId),
					new CorrelationId(request.CorrelationId),
					request.ClientIpAddress),
				cancellationToken);
		}
		catch (AuthorizationUserNotFoundException)
		{
			return NotFound(new ProblemDetails
			{
				Status = StatusCodes.Status404NotFound,
				Title = "Користувача не знайдено",
				Detail = "Користувача з таким nickname не знайдено.",
				Extensions = { ["code"] = AuthorizationErrorCodes.UserNotFound }
			});
		}
		catch (AuthorizationIdentifiersNotLinkedException)
		{
			return Conflict(new ProblemDetails
			{
				Status = StatusCodes.Status409Conflict,
				Title = "Ідентифікатори не прив’язані",
				Detail = "За цим nickname не можна авторизуватися з поточним Social Club або Discord обліковим записом.",
				Extensions = { ["code"] = AuthorizationErrorCodes.IdentifiersNotLinked }
			});
		}

		return Ok(IdentityFlowResponse.FromResult(result));
	}
}
