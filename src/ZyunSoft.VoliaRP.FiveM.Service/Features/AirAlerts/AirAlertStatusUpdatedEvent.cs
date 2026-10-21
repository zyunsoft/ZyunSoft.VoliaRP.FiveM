using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts;

/// <summary>Публікує на сервер повний стан повітряних тривог за локаціями.</summary>
[EventPayloadType(EventType)]
public sealed class AirAlertStatusUpdatedEvent : IEventPayload
{
	public const string EventType = "air-alerts.status.updated";

	public IReadOnlyList<AirAlertLocation> Alerts { get; init; } = [];
}
