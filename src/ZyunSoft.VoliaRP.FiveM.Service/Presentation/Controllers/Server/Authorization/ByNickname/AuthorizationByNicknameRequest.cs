using System.ComponentModel.DataAnnotations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Authorization.ByNickname;

public sealed class AuthorizationByNicknameRequest
{
	[Required]
	public string Nickname { get; init; } = string.Empty;

	[Required]
	public string SocialClubId { get; init; } = string.Empty;

	public string? DiscordId { get; init; }

	[Required]
	[MinLength(16)]
	public string CorrelationId { get; init; } = string.Empty;

	[Required]
	public string ClientIpAddress { get; init; } = string.Empty;
}
