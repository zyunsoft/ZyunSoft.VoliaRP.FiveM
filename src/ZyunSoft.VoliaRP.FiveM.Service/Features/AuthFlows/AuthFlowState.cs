namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

/// <summary>
/// Захищений контекст, який проходить через Identity як opaque state.
/// </summary>
public sealed record AuthFlowState(
	AuthFlowTarget Target,
	string CorrelationId,
	string? SocialClubId,
	string? DiscordId,
	DateTimeOffset IssuedAt);
