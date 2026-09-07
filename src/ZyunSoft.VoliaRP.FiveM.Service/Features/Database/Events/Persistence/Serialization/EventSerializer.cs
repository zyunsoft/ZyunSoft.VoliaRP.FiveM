using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence.Serialization.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence.Serialization;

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

		try
		{
			return JsonSerializer.Serialize(payload, payload.GetType(), serializerOptions);
		}
		catch (JsonException)
		{
			throw new EventPayloadSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new EventPayloadSerializationFailedException();
		}
	}

	public string Serialize<TPayload>(TPayload payload)
		where TPayload : IEventPayload
	{
		ArgumentNullException.ThrowIfNull(payload);

		try
		{
			return JsonSerializer.Serialize(payload, serializerOptions);
		}
		catch (JsonException)
		{
			throw new EventPayloadSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new EventPayloadSerializationFailedException();
		}
	}

	public TPayload Deserialize<TPayload>(string payload)
		where TPayload : IEventPayload
	{
		if (string.IsNullOrWhiteSpace(payload))
		{
			throw new EventPayloadRequiredException();
		}

		try
		{
			TPayload? deserializedPayload = JsonSerializer.Deserialize<TPayload>(payload, serializerOptions);

			return deserializedPayload ?? throw new EventPayloadDeserializationFailedException();
		}
		catch (JsonException)
		{
			throw new EventPayloadDeserializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new EventPayloadDeserializationFailedException();
		}
	}

	public string? SerializeContext(EventContext? context)
	{
		if (context is null)
		{
			return null;
		}

		try
		{
			return JsonSerializer.Serialize(context, serializerOptions);
		}
		catch (JsonException)
		{
			throw new EventContextSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new EventContextSerializationFailedException();
		}
	}

	public EventContext? DeserializeContext(string? context)
	{
		if (string.IsNullOrWhiteSpace(context))
		{
			return null;
		}

		try
		{
			return JsonSerializer.Deserialize<EventContext>(context, serializerOptions)
				?? throw new EventContextSerializationFailedException();
		}
		catch (JsonException)
		{
			throw new EventContextSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new EventContextSerializationFailedException();
		}
	}

	public IEventPayload Deserialize(string eventType, string payload)
	{
		if (string.IsNullOrWhiteSpace(payload))
		{
			throw new EventPayloadRequiredException();
		}

		Type payloadType = payloadTypeResolver.Resolve(eventType);

		try
		{
			var deserializedPayload = JsonSerializer.Deserialize(payload, payloadType, serializerOptions);

			return deserializedPayload as IEventPayload
				?? throw new EventPayloadDeserializationFailedException();
		}
		catch (JsonException)
		{
			throw new EventPayloadDeserializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new EventPayloadDeserializationFailedException();
		}
	}
}
