
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

public sealed record Session(
	SessionId Id,
	string Secret,
	IdentityUserId IdentityUserId,
	UserId UserId,
	SessionTarget Target,
	SessionStatus Status,
	DateTimeOffset CreatedAt,
	DateTimeOffset LastValidatedAt,
	DateTimeOffset ExpiresAt);
