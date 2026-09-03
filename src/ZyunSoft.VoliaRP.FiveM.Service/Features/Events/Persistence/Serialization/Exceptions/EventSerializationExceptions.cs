using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Serialization.Exceptions;

/// <summary>
/// Базовий виняток серіалізації подій.
/// </summary>
public abstract class EventSerializationException : EventException
{
	protected EventSerializationException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(EventSerializationException))
	{
	}
}

public sealed class EventPayloadRequiredException : EventSerializationException
{
	public EventPayloadRequiredException()
		: base("event_payload_required", "EventPayloadRequired", "Дані події є обов'язковими.")
	{
	}
}

public sealed class EventPayloadTypeMismatchException : EventSerializationException
{
	public EventPayloadTypeMismatchException()
		: base("event_payload_type_mismatch", "EventPayloadTypeMismatch", "Тип даних події не відповідає очікуваному.")
	{
	}
}

public sealed class EventPayloadDeserializationFailedException : EventSerializationException
{
	public EventPayloadDeserializationFailedException()
		: base("event_payload_deserialization_failed", "EventPayloadDeserializationFailed", "Не вдалося розібрати дані події.")
	{
	}
}

public sealed class EventPayloadSerializationFailedException : EventSerializationException
{
	public EventPayloadSerializationFailedException()
		: base("event_payload_serialization_failed", "EventPayloadSerializationFailed", "Не вдалося зберегти дані події.")
	{
	}
}

public sealed class EventContextSerializationFailedException : EventSerializationException
{
	public EventContextSerializationFailedException()
		: base("event_context_serialization_failed", "EventContextSerializationFailed", "Не вдалося зберегти контекст події.")
	{
	}
}
