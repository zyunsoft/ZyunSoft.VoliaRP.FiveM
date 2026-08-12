using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration;

/// <summary>
/// Реєстр відповідностей типу події до CLR-типу payload.
/// </summary>
public sealed class ServiceEventPayloadTypeRegistry(
	IOptions<ServiceEventPayloadTypeRegistryOptions> options)
{
	private readonly Dictionary<string, Type> payloadTypes =
		new(options.Value.PayloadTypes, StringComparer.Ordinal);

	public Type Resolve(string eventType)
	{
		if (string.IsNullOrWhiteSpace(eventType))
		{
			throw new ServiceEventTypeRequiredException();
		}

		if (!payloadTypes.TryGetValue(eventType, out Type? payloadType))
		{
			throw new ServiceEventPayloadTypeNotRegisteredException();
		}

		if (!typeof(IServiceEventPayload).IsAssignableFrom(payloadType))
		{
			throw new ServiceEventPayloadTypeInvalidException();
		}

		return payloadType;
	}

	public string ResolveEventType<TPayload>()
		where TPayload : IServiceEventPayload
	{
		KeyValuePair<string, Type> registration = payloadTypes
			.FirstOrDefault(pair => pair.Value == typeof(TPayload));

		return registration.Key
			?? throw new ServiceEventPayloadTypeNotRegisteredException();
	}
}
