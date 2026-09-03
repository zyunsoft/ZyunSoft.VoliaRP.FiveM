using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events;

/// <summary>
/// Створює та зберігає events.
/// </summary>
public sealed class EventPublisher(
	IEventRepository eventRepository,
	EventPayloadTypeRegistry payloadTypeRegistry)
{
	public async Task<Event<TPayload>> PublishAsync<TPayload>(
		TPayload payload,
		EventContext? context = null,
		CancellationToken cancellationToken = default)
		where TPayload : IEventPayload
	{
		ArgumentNullException.ThrowIfNull(payload);

		var type = payloadTypeRegistry.ResolveEventType<TPayload>();

		Event<TPayload> @event = Event.Create(type, payload, DateTimeOffset.UtcNow, context);
		await eventRepository.CreateAsync(@event, cancellationToken);

		return @event;
	}
}
