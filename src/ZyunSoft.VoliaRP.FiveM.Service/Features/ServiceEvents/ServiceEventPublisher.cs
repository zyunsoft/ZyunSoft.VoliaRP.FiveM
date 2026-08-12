using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

/// <summary>
/// Створює та зберігає service events.
/// </summary>
public sealed class ServiceEventPublisher(
	IServiceEventRepository serviceEventRepository,
	ServiceEventPayloadTypeRegistry payloadTypeRegistry)
{
	public async Task<ServiceEvent<TPayload>> PublishAsync<TPayload>(
		TPayload payload,
		ServiceEventContext? context = null,
		CancellationToken cancellationToken = default)
		where TPayload : IServiceEventPayload
	{
		ArgumentNullException.ThrowIfNull(payload);

		var type = payloadTypeRegistry.ResolveEventType<TPayload>();

		ServiceEvent<TPayload> serviceEvent = ServiceEvent.Create(type, payload, DateTimeOffset.UtcNow, context);
		await serviceEventRepository.CreateAsync(serviceEvent, cancellationToken);

		return serviceEvent;
	}
}
