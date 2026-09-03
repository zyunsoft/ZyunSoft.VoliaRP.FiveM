using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Exceptions;

/// <summary>
/// Базовий виняток persistence-рівня подій.
/// </summary>
public abstract class EventPersistenceException : EventException
{
	protected EventPersistenceException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(EventPersistenceException))
	{
	}
}

public sealed class EventPollTakeMustBeGreaterThanZeroException : EventPersistenceException
{
	public EventPollTakeMustBeGreaterThanZeroException()
		: base(
			"event_poll_take_must_be_greater_than_zero",
			"EventPollTakeMustBeGreaterThanZero",
			"Кількість подій для отримання має бути більшою за нуль.")
	{
	}
}
