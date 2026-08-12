using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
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

		IdentityFlowStartResult result = await startAuthorizationWorkflow.ExecuteAsync(
			AuthFlowTarget.Server,
			new AuthorizationByNicknameCommand(
				request.Nickname,
				request.SocialClubId,
				request.DiscordId,
				request.CorrelationId,
				request.ClientIpAddress),
			cancellationToken);

		return Ok(IdentityFlowResponse.FromResult(result));
	}
}
