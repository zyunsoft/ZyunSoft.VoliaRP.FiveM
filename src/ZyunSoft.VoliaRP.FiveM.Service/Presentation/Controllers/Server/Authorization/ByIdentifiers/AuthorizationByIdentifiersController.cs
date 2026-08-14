using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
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

		IdentityFlowStartResult result;
		try
		{
			result = await startAuthorizationWorkflow.ExecuteAsync(
				AuthFlowTarget.Server,
				new AuthorizationByIdentifiersCommand(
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
				Detail = "Користувача не знайдено за Social Club або Discord ідентифікатором.",
				Extensions = { ["code"] = AuthorizationErrorCodes.UserNotFound }
			});
		}

		return Ok(IdentityFlowResponse.FromResult(result));
	}
}
