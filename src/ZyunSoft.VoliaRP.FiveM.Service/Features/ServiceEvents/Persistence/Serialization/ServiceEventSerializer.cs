using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Persistence.Serialization;

/// <summary>
/// JSON-серіалізатор payload service events для persistence-шару.
/// </summary>
internal sealed class ServiceEventSerializer(
	ServiceEventPayloadTypeRegistry payloadTypeResolver,
	JsonSerializerOptions serializerOptions)
{
	public string Serialize(IServiceEventPayload payload)
	{
		ArgumentNullException.ThrowIfNull(payload);

		try
		{
			return JsonSerializer.Serialize(payload, payload.GetType(), serializerOptions);
		}
		catch (JsonException)
		{
			throw new ServiceEventPayloadSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new ServiceEventPayloadSerializationFailedException();
		}
	}

	public string Serialize<TPayload>(TPayload payload)
		where TPayload : IServiceEventPayload
	{
		ArgumentNullException.ThrowIfNull(payload);

		try
		{
			return JsonSerializer.Serialize(payload, serializerOptions);
		}
		catch (JsonException)
		{
			throw new ServiceEventPayloadSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new ServiceEventPayloadSerializationFailedException();
		}
	}

	public TPayload Deserialize<TPayload>(string payload)
		where TPayload : IServiceEventPayload
	{
		if (string.IsNullOrWhiteSpace(payload))
		{
			throw new ServiceEventPayloadRequiredException();
		}

		try
		{
			TPayload? deserializedPayload = JsonSerializer.Deserialize<TPayload>(payload, serializerOptions);

			return deserializedPayload ?? throw new ServiceEventPayloadDeserializationFailedException();
		}
		catch (JsonException)
		{
			throw new ServiceEventPayloadDeserializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new ServiceEventPayloadDeserializationFailedException();
		}
	}

	public string? SerializeContext(ServiceEventContext? context)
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
			throw new ServiceEventContextSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new ServiceEventContextSerializationFailedException();
		}
	}

	public ServiceEventContext? DeserializeContext(string? context)
	{
		if (string.IsNullOrWhiteSpace(context))
		{
			return null;
		}

		try
		{
			return JsonSerializer.Deserialize<ServiceEventContext>(context, serializerOptions)
				?? throw new ServiceEventContextSerializationFailedException();
		}
		catch (JsonException)
		{
			throw new ServiceEventContextSerializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new ServiceEventContextSerializationFailedException();
		}
	}

	public IServiceEventPayload Deserialize(string eventType, string payload)
	{
		if (string.IsNullOrWhiteSpace(payload))
		{
			throw new ServiceEventPayloadRequiredException();
		}

		Type payloadType = payloadTypeResolver.Resolve(eventType);

		try
		{
			var deserializedPayload = JsonSerializer.Deserialize(payload, payloadType, serializerOptions);

			return deserializedPayload as IServiceEventPayload
				?? throw new ServiceEventPayloadDeserializationFailedException();
		}
		catch (JsonException)
		{
			throw new ServiceEventPayloadDeserializationFailedException();
		}
		catch (NotSupportedException)
		{
			throw new ServiceEventPayloadDeserializationFailedException();
		}
	}
}
