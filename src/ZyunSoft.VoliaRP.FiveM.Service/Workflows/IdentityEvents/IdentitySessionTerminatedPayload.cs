using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents;

/// <summary>
/// Повідомляє споживачів про завершення Identity-сесії.
/// Споживач сам визначає, чи належить сесія йому.
/// </summary>
[ServiceEventType("identity.session-terminated")]
public sealed record IdentitySessionTerminatedPayload(
	Guid DeliveryId,
	SessionId SessionId,
	SessionTarget Target) : IServiceEventPayload;
