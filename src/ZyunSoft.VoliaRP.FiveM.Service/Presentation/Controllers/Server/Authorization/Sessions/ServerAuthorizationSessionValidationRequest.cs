using System.ComponentModel.DataAnnotations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.Sessions;

public sealed class ServerAuthorizationSessionValidationRequest
{
	[Required]
	public Guid SessionId { get; init; }

	[Required]
	public string SessionSecret { get; init; } = string.Empty;
}
