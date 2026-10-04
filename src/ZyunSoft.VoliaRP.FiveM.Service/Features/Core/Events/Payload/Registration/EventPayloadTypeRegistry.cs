using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration;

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
			throw new EventPayloadTypeRequiredException();
		}

		if (!payloadTypes.TryGetValue(eventType, out Type? payloadType))
		{
			throw new InvalidOperationException($"Тип даних події '{eventType}' не зареєстрований.");
		}

		if (!typeof(IEventPayload).IsAssignableFrom(payloadType))
		{
			throw new InvalidOperationException(
				$"Зареєстрований тип даних події '{eventType}' не реалізує {nameof(IEventPayload)}.");
		}

		return payloadType;
	}

	public string ResolveEventType<TPayload>()
		where TPayload : IEventPayload
	{
		KeyValuePair<string, Type> registration = payloadTypes
			.FirstOrDefault(pair => pair.Value == typeof(TPayload));

		return registration.Key
			?? throw new InvalidOperationException(
				$"Тип даних події '{typeof(TPayload)}' не зареєстрований.");
	}
}
