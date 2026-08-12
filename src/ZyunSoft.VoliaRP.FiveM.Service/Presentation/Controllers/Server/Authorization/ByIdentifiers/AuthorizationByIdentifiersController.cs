using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.ByIdentifiers;

[Route("api/server/authorization/identifiers")]
public sealed class AuthorizationByIdentifiersController(
	StartAuthorizationWorkflow startAuthorizationWorkflow) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<IdentityFlowResponse>> StartAsync(
		[FromBody] AuthorizationByIdentifiersRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IdentityFlowStartResult result = await startAuthorizationWorkflow.ExecuteAsync(
			AuthFlowTarget.Server,
			new AuthorizationByIdentifiersCommand(
				request.SocialClubId,
				request.DiscordId,
				request.CorrelationId,
				request.ClientIpAddress),
			cancellationToken);

		return Ok(IdentityFlowResponse.FromResult(result));
	}
}
