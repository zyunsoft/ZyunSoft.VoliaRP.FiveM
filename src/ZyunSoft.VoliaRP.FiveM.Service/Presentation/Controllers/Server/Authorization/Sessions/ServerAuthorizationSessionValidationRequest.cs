using System.ComponentModel.DataAnnotations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.Sessions;

public sealed class ServerAuthorizationSessionValidationRequest
{
	[Required]
	public Guid SessionId { get; init; }

	[Required]
	[StringLength(4096, MinimumLength = 1)]
	public string SessionSecret { get; init; } = string.Empty;

	[Required]
	[StringLength(128, MinimumLength = 1)]
	public string SocialClubId { get; init; } = string.Empty;

	[StringLength(64, MinimumLength = 1)]
	public string? DiscordId { get; init; }

	public bool RequireFreshIdentityValidation { get; init; }
}
