
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
/// <summary>
/// Захищений контекст, який проходить через Identity як opaque state.
/// </summary>
public sealed record AuthFlowState(
	AuthFlowTarget Target,
	CorrelationId CorrelationId,
	SocialClubId? SocialClubId,
	DiscordId? DiscordId,
	DateTimeOffset IssuedAt);
