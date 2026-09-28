using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Serialization;

/// <summary>
/// JSON-серіалізатор payload events для persistence-шару.
/// </summary>
internal sealed class EventSerializer(
	EventPayloadTypeRegistry payloadTypeResolver,
	JsonSerializerOptions serializerOptions)
{
	public string Serialize(IEventPayload payload)
	{
		ArgumentNullException.ThrowIfNull(payload);

		return JsonSerializer.Serialize(payload, payload.GetType(), serializerOptions);
	}

	public IEventPayload Deserialize(string eventType, string payload)
	{
		Type payloadType = payloadTypeResolver.Resolve(eventType);

		var deserializedPayload = JsonSerializer.Deserialize(payload, payloadType, serializerOptions);

		return deserializedPayload as IEventPayload
			?? throw new JsonException("Дані події не можуть бути порожнім значенням.");
	}
}
