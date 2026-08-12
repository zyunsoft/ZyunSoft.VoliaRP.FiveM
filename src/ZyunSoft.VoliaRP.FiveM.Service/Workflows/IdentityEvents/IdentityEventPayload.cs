using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents;

/// <summary>
/// Універсальний payload для Identity-подій, які ще не мають окремого контракту.
/// </summary>
[ServiceEventType("identity.event")]
public sealed record IdentityEventPayload(
	string EventType,
	Guid DeliveryId,
	int Attempt,
	JsonElement Payload) : IServiceEventPayload;
