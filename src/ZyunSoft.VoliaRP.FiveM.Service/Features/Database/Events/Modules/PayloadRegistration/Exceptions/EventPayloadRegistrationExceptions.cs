using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Exceptions;

/// <summary>
/// Базовий виняток реєстрації payload-типів подій.
/// </summary>
public abstract class EventPayloadRegistrationException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : EventException(code, messageKey, defaultMessage, statusCode, typeof(EventPayloadRegistrationException))
{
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
