using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents;

/// <summary>
/// Повідомляє споживачів про завершення Identity-сесії.
/// Споживач сам визначає, чи належить сесія йому.
/// </summary>
[ServiceEventType("identity.session-terminated")]
public sealed record IdentitySessionTerminatedPayload(
	Guid DeliveryId,
	Guid SessionId,
	SessionTarget Target) : IServiceEventPayload;
