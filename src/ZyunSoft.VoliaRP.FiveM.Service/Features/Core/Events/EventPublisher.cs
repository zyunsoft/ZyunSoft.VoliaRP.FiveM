using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events;

/// <summary>
/// Публікує events у журналі подій.
/// </summary>
public sealed class EventPublisher(
	IEventRepository eventRepository,
	EventPayloadTypeRegistry payloadTypeRegistry)
{
	public async Task<Event<TPayload>> PublishAsync<TPayload>(
		TPayload payload,
		CancellationToken cancellationToken = default)
		where TPayload : IEventPayload
	{
		ArgumentNullException.ThrowIfNull(payload);

		var type = payloadTypeRegistry.ResolveEventType<TPayload>();

		Event<TPayload> @event = Event.Create(type, payload, DateTimeOffset.UtcNow);
		await eventRepository.CreateAsync(@event, cancellationToken);

		return @event;
	}
}
