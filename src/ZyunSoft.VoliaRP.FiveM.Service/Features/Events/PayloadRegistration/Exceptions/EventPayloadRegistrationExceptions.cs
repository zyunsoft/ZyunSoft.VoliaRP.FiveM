using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.PayloadRegistration.Exceptions;

/// <summary>
/// Базовий виняток реєстрації payload-типів подій.
/// </summary>
public abstract class EventPayloadRegistrationException : EventException
{
	protected EventPayloadRegistrationException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(EventPayloadRegistrationException))
	{
	}
}

public sealed class EventPayloadTypeNotRegisteredException : EventPayloadRegistrationException
{
	public EventPayloadTypeNotRegisteredException()
		: base(
			"event_payload_type_not_registered",
			"EventPayloadTypeNotRegistered",
			"Тип даних події не зареєстрований.")
	{
	}
}

public sealed class EventPayloadTypeInvalidException : EventPayloadRegistrationException
{
	public EventPayloadTypeInvalidException()
		: base(
			"event_payload_type_invalid",
			"EventPayloadTypeInvalid",
			"Тип даних події некоректний.")
	{
	}
}
