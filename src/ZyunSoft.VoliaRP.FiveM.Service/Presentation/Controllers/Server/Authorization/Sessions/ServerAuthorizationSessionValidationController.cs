using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Sessions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.Sessions;

[Route("api/server/authorization/session/validate")]
public sealed class ServerAuthorizationSessionValidationController(
	ValidateAuthorizationSessionWorkflow validateAuthorizationSessionWorkflow) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<ServerAuthorizationSessionValidationResponse>> ValidateAsync(
		[FromBody] ServerAuthorizationSessionValidationRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		AuthorizationSessionValidationResult result = await validateAuthorizationSessionWorkflow.ExecuteAsync(
			new AuthorizationSessionCredentials(request.SessionId, request.SessionSecret),
			cancellationToken);

		return Ok(ServerAuthorizationSessionValidationResponse.FromResult(result));
	}
}
