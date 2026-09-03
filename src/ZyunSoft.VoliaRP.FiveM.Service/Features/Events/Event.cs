using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events;

/// <summary>
/// Подія сервісу, яка видається одному FiveM consumer через long polling.
/// </summary>
public class Event
{
	public const int MaxTypeLength = 256;

	protected Event(
		Guid id,
		long sequence,
		string type,
		IEventPayload payload,
		EventContext? context,
		DateTimeOffset createdAt,
		DateTimeOffset? leaseUntil,
		int attemptCount,
		DateTimeOffset? acknowledgedAt)
	{
		if (string.IsNullOrWhiteSpace(type))
		{
			throw new EventTypeRequiredException();
		}

		if (type.Length > MaxTypeLength)
		{
			throw new EventTypeTooLongException();
		}

		ArgumentNullException.ThrowIfNull(payload);

		if (sequence < 0)
		{
			throw new EventSequenceMustBeNonNegativeException();
		}

		if (attemptCount < 0)
		{
			throw new EventAttemptCountMustBeNonNegativeException();
		}

		Id = id;
		Sequence = sequence;
		Type = type;
		Payload = payload;
		Context = context;
		CreatedAt = createdAt;
		LeaseUntil = leaseUntil;
		AttemptCount = attemptCount;
		AcknowledgedAt = acknowledgedAt;
	}

	public Guid Id { get; }

	public long Sequence { get; private set; }

	public string Type { get; }

	public IEventPayload Payload { get; }

	public EventContext? Context { get; }

	public DateTimeOffset CreatedAt { get; }

	public DateTimeOffset? LeaseUntil { get; private set; }

	public int AttemptCount { get; private set; }

	public DateTimeOffset? AcknowledgedAt { get; private set; }

	public bool IsAcknowledged => AcknowledgedAt.HasValue;

	public bool IsLeased(DateTimeOffset now)
	{
		return LeaseUntil.HasValue && LeaseUntil.Value > now;
	}

	public bool CanBeLeased(DateTimeOffset now)
	{
		return !IsAcknowledged && !IsLeased(now);
	}

	public static Event<TPayload> Create<TPayload>(
		string type,
		TPayload payload,
		DateTimeOffset createdAt,
		EventContext? context = null)
		where TPayload : IEventPayload
	{
		return new Event<TPayload>(
			id: Guid.NewGuid(),
			sequence: 0,
			type: type,
			payload: payload,
			context: context,
			createdAt: createdAt,
			leaseUntil: null,
			attemptCount: 0,
			acknowledgedAt: null);
	}

	public static Event<TPayload> Restore<TPayload>(
		Guid id,
		long sequence,
		string type,
		TPayload payload,
		EventContext? context,
		DateTimeOffset createdAt,
		DateTimeOffset? leaseUntil,
		int attemptCount,
		DateTimeOffset? acknowledgedAt)
		where TPayload : IEventPayload
	{
		return new Event<TPayload>(
			id,
			sequence,
			type,
			payload,
			context,
			createdAt,
			leaseUntil,
			attemptCount,
			acknowledgedAt);
	}

	public void AssignSequence(long sequence)
	{
		if (sequence <= 0)
		{
			throw new EventSequenceMustBeGreaterThanZeroException();
		}

		if (Sequence > 0)
		{
			throw new EventSequenceAlreadyAssignedException();
		}

		Sequence = sequence;
	}

	public void Lease(DateTimeOffset now, TimeSpan duration)
	{
		if (duration <= TimeSpan.Zero)
		{
			throw new EventLeaseDurationMustBeGreaterThanZeroException();
		}

		if (IsAcknowledged)
		{
			throw new EventAlreadyAcknowledgedException();
		}

		if (IsLeased(now))
		{
			throw new EventAlreadyLeasedException();
		}

		LeaseUntil = now.Add(duration);
		AttemptCount++;
	}

	public void Acknowledge(DateTimeOffset acknowledgedAt)
	{
		if (IsAcknowledged)
		{
			throw new EventAlreadyAcknowledgedException();
		}

		AcknowledgedAt = acknowledgedAt;
		LeaseUntil = null;
	}

	public void ReleaseLease()
	{
		if (IsAcknowledged)
		{
			throw new EventAlreadyAcknowledgedException();
		}

		LeaseUntil = null;
	}
}

/// <summary>
/// Типізована подія сервісу.
/// </summary>
public sealed class Event<TPayload> : Event
	where TPayload : IEventPayload
{
	internal Event(
		Guid id,
		long sequence,
		string type,
		TPayload payload,
		EventContext? context,
		DateTimeOffset createdAt,
		DateTimeOffset? leaseUntil,
		int attemptCount,
		DateTimeOffset? acknowledgedAt)
		: base(id, sequence, type, payload, context, createdAt, leaseUntil, attemptCount, acknowledgedAt)
	{
	}

	public new TPayload Payload => (TPayload)base.Payload;
}
