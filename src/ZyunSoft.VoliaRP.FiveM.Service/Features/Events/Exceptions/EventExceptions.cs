using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Exceptions;

/// <summary>
/// Базовий виняток доменної моделі події.
/// </summary>
public abstract class EventException : DomainException
{
	protected EventException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400,
		Type? resourceType = null)
		: base(code, messageKey, defaultMessage, statusCode, resourceType ?? typeof(EventException))
	{
	}
}

public sealed class EventTypeRequiredException : EventException
{
	public EventTypeRequiredException()
		: base("event_type_required", "EventTypeRequired", "Тип події є обов'язковим.")
	{
	}
}

public sealed class EventTypeTooLongException : EventException
{
	public EventTypeTooLongException()
		: base("event_type_too_long", "EventTypeTooLong", "Тип події має некоректну довжину.")
	{
	}
}

public sealed class EventSequenceMustBeNonNegativeException : EventException
{
	public EventSequenceMustBeNonNegativeException()
		: base("event_sequence_must_be_non_negative", "EventSequenceMustBeNonNegative", "Послідовність події не може бути від'ємною.")
	{
	}
}

public sealed class EventAttemptCountMustBeNonNegativeException : EventException
{
	public EventAttemptCountMustBeNonNegativeException()
		: base("event_attempt_count_must_be_non_negative", "EventAttemptCountMustBeNonNegative", "Кількість спроб не може бути від'ємною.")
	{
	}
}

public sealed class EventSequenceMustBeGreaterThanZeroException : EventException
{
	public EventSequenceMustBeGreaterThanZeroException()
		: base("event_sequence_must_be_greater_than_zero", "EventSequenceMustBeGreaterThanZero", "Послідовність події має бути більшою за нуль.")
	{
	}
}

public sealed class EventSequenceAlreadyAssignedException : EventException
{
	public EventSequenceAlreadyAssignedException()
		: base("event_sequence_already_assigned", "EventSequenceAlreadyAssigned", "Послідовність події вже призначена.")
	{
	}
}

public sealed class EventLeaseDurationMustBeGreaterThanZeroException : EventException
{
	public EventLeaseDurationMustBeGreaterThanZeroException()
		: base("event_lease_duration_must_be_greater_than_zero", "EventLeaseDurationMustBeGreaterThanZero", "Тривалість оренди події має бути більшою за нуль.")
	{
	}
}

public sealed class EventAlreadyAcknowledgedException : EventException
{
	public EventAlreadyAcknowledgedException()
		: base("event_already_acknowledged", "EventAlreadyAcknowledged", "Подія вже підтверджена.")
	{
	}
}

public sealed class EventAlreadyLeasedException : EventException
{
	public EventAlreadyLeasedException()
		: base("event_already_leased", "EventAlreadyLeased", "Подія вже отримана в обробку.")
	{
	}
}
