namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

public sealed record AuthFlow(
	Guid FlowId,
	AuthFlowTarget Target,
	Guid? ExternalUserId,
	string? SocialClubId,
	string? DiscordId,
	string CorrelationId,
	string AuthorizationUrl,
	string ProtectedState,
	AuthFlowStatus Status,
	DateTimeOffset CreatedAt,
	DateTimeOffset ExpiresAt);
