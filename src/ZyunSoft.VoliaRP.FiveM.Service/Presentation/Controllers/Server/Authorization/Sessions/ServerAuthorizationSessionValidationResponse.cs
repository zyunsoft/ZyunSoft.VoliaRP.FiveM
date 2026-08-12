using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Sessions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.Sessions;

public sealed class ServerAuthorizationSessionValidationResponse
{
	public required Guid SessionId { get; init; }
	public required Guid ExternalUserId { get; init; }
	public required long UserId { get; init; }

	public static ServerAuthorizationSessionValidationResponse FromResult(
		AuthorizationSessionValidationResult result)
	{
		ArgumentNullException.ThrowIfNull(result);

		return new ServerAuthorizationSessionValidationResponse
		{
			SessionId = result.Session.Id,
			ExternalUserId = result.User.Data.ExternalId,
			UserId = result.User.Id
		};
	}
}
