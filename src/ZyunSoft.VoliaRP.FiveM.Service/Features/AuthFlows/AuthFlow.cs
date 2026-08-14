
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

public sealed record AuthFlow(
	[property: JsonPropertyName("flowId")] AuthFlowId Id,
	AuthFlowTarget Target,
	[property: JsonPropertyName("identityUserId")] IdentityUserId? IdentityUserId,
	SocialClubId? SocialClubId,
	DiscordId? DiscordId,
	CorrelationId CorrelationId,
	string AuthorizationUrl,
	string ProtectedState,
	AuthFlowStatus Status,
	DateTimeOffset CreatedAt,
	DateTimeOffset ExpiresAt);
