using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.UseCases;

/// <summary>
/// Створює та зберігає events.
/// </summary>
public sealed class PublishEventUseCase(
	IEventRepository eventRepository,
	EventPayloadTypeRegistry payloadTypeRegistry)
{
	public async Task<Event<TPayload>> ExecuteAsync<TPayload>(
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
