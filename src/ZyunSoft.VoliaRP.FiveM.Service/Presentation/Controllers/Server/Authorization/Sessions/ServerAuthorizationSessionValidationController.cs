using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;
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

		try
		{
			AuthorizationSessionValidationResult result = await validateAuthorizationSessionWorkflow.ExecuteAsync(
				new AuthorizationSessionCredentials(
					new SessionId(request.SessionId),
					request.SessionSecret,
					new SocialClubId(request.SocialClubId),
					string.IsNullOrWhiteSpace(request.DiscordId) ? null : new DiscordId(request.DiscordId),
					request.RequireFreshIdentityValidation),
				cancellationToken);

			return Ok(ServerAuthorizationSessionValidationResponse.FromResult(result));
		}
		catch (AuthorizationSessionException exception) when (
			exception is AuthorizationSessionCredentialsRequiredException or AuthorizationSessionCredentialsInvalidException)
		{
			return Unauthorized(new ProblemDetails
			{
				Status = StatusCodes.Status401Unauthorized,
				Title = "Сесія авторизації недійсна"
			});
		}
		catch (AuthorizationSessionUserNotFoundException)
		{
			return Unauthorized(new ProblemDetails
			{
				Status = StatusCodes.Status401Unauthorized,
				Title = "Користувача сесії не знайдено"
			});
		}
		catch (AuthorizationSessionIdentifierMismatchException)
		{
			ProblemDetails problem = new()
			{
				Status = StatusCodes.Status403Forbidden,
				Title = "Ідентифікатори гравця не відповідають сесії"
			};
			problem.Extensions["code"] = AuthorizationErrorCodes.IdentifierMismatch;
			return StatusCode(StatusCodes.Status403Forbidden, problem);
		}
	}
}
