using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Exceptions;

/// <summary>
/// Базовий виняток реєстрації типів payload подій.
/// </summary>
public abstract class EventPayloadRegistrationException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: EventException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(EventPayloadRegistrationException));

/// <summary>
/// Для пошуку payload не передано тип події.
/// </summary>
public sealed class EventPayloadTypeRequiredException()
	: EventPayloadRegistrationException(
		"event_payload_type_required",
		"EventPayloadTypeRequired",
		"Тип payload події є обов’язковим.")
{
}
