using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Registration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.Registration;

[Route("api/server/authorization/registration")]
public sealed class ServerAuthorizationRegistrationController(
	StartAuthorizationRegistrationWorkflow startAuthorizationRegistrationWorkflow) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<IdentityFlowResponse>> StartAsync(
		[FromBody] ServerAuthorizationRegistrationRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IdentityFlowStartResult result = await startAuthorizationRegistrationWorkflow.ExecuteAsync(
			AuthFlowTarget.Server,
			new AuthorizationRegistrationCommand(
				request.SocialClubId,
				request.DiscordId,
				request.CorrelationId,
				request.ClientIpAddress),
			cancellationToken);

		return Ok(IdentityFlowResponse.FromResult(result));
	}
}
