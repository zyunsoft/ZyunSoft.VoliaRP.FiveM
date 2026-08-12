namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

public sealed record Session(
	Guid Id,
	string Secret,
	Guid ExternalUserId,
	long UserId,
	SessionTarget Target,
	SessionStatus Status,
	DateTimeOffset CreatedAt,
	DateTimeOffset LastValidatedAt,
	DateTimeOffset ExpiresAt);
