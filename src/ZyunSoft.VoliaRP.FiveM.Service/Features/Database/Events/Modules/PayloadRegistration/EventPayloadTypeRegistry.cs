using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;

/// <summary>
/// Реєстр відповідностей типу події до CLR-типу payload.
/// </summary>
public sealed class EventPayloadTypeRegistry(
	IOptions<EventPayloadTypeRegistryOptions> options)
{
	private readonly Dictionary<string, Type> payloadTypes =
		new(options.Value.PayloadTypes, StringComparer.Ordinal);

	public Type Resolve(string eventType)
	{
		if (string.IsNullOrWhiteSpace(eventType))
		{
			throw new EventTypeRequiredException();
		}

		if (!payloadTypes.TryGetValue(eventType, out Type? payloadType))
		{
			throw new EventPayloadTypeNotRegisteredException();
		}

		if (!typeof(IEventPayload).IsAssignableFrom(payloadType))
		{
			throw new EventPayloadTypeInvalidException();
		}

		return payloadType;
	}

	public string ResolveEventType<TPayload>()
		where TPayload : IEventPayload
	{
		KeyValuePair<string, Type> registration = payloadTypes
			.FirstOrDefault(pair => pair.Value == typeof(TPayload));

		return registration.Key
			?? throw new EventPayloadTypeNotRegisteredException();
	}
}
