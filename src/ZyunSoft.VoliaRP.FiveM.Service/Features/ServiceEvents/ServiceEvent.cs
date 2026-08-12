namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

/// <summary>
/// Подія сервісу, яка видається одному FiveM consumer через long polling.
/// </summary>
public class ServiceEvent
{
	public const int MaxTypeLength = 256;

	protected ServiceEvent(
		Guid id,
		long sequence,
		string type,
		IServiceEventPayload payload,
		ServiceEventContext? context,
		DateTimeOffset createdAt,
		DateTimeOffset? leaseUntil,
		int attemptCount,
		DateTimeOffset? acknowledgedAt)
	{
		if (string.IsNullOrWhiteSpace(type))
		{
			throw new ServiceEventTypeRequiredException();
		}

		if (type.Length > MaxTypeLength)
		{
			throw new ServiceEventTypeTooLongException();
		}

		ArgumentNullException.ThrowIfNull(payload);

		if (sequence < 0)
		{
			throw new ServiceEventSequenceMustBeNonNegativeException();
		}

		if (attemptCount < 0)
		{
			throw new ServiceEventAttemptCountMustBeNonNegativeException();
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

	public IServiceEventPayload Payload { get; }

	public ServiceEventContext? Context { get; }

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

	public static ServiceEvent<TPayload> Create<TPayload>(
		string type,
		TPayload payload,
		DateTimeOffset createdAt,
		ServiceEventContext? context = null)
		where TPayload : IServiceEventPayload
	{
		return new ServiceEvent<TPayload>(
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

	public static ServiceEvent<TPayload> Restore<TPayload>(
		Guid id,
		long sequence,
		string type,
		TPayload payload,
		ServiceEventContext? context,
		DateTimeOffset createdAt,
		DateTimeOffset? leaseUntil,
		int attemptCount,
		DateTimeOffset? acknowledgedAt)
		where TPayload : IServiceEventPayload
	{
		return new ServiceEvent<TPayload>(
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
			throw new ServiceEventSequenceMustBeGreaterThanZeroException();
		}

		if (Sequence > 0)
		{
			throw new ServiceEventSequenceAlreadyAssignedException();
		}

		Sequence = sequence;
	}

	public void Lease(DateTimeOffset now, TimeSpan duration)
	{
		if (duration <= TimeSpan.Zero)
		{
			throw new ServiceEventLeaseDurationMustBeGreaterThanZeroException();
		}

		if (IsAcknowledged)
		{
			throw new ServiceEventAlreadyAcknowledgedException();
		}

		if (IsLeased(now))
		{
			throw new ServiceEventAlreadyLeasedException();
		}

		LeaseUntil = now.Add(duration);
		AttemptCount++;
	}

	public void Acknowledge(DateTimeOffset acknowledgedAt)
	{
		if (IsAcknowledged)
		{
			throw new ServiceEventAlreadyAcknowledgedException();
		}

		AcknowledgedAt = acknowledgedAt;
		LeaseUntil = null;
	}

	public void ReleaseLease()
	{
		if (IsAcknowledged)
		{
			throw new ServiceEventAlreadyAcknowledgedException();
		}

		LeaseUntil = null;
	}
}

/// <summary>
/// Типізована подія сервісу.
/// </summary>
public sealed class ServiceEvent<TPayload> : ServiceEvent
	where TPayload : IServiceEventPayload
{
	internal ServiceEvent(
		Guid id,
		long sequence,
		string type,
		TPayload payload,
		ServiceEventContext? context,
		DateTimeOffset createdAt,
		DateTimeOffset? leaseUntil,
		int attemptCount,
		DateTimeOffset? acknowledgedAt)
		: base(id, sequence, type, payload, context, createdAt, leaseUntil, attemptCount, acknowledgedAt)
	{
	}

	public new TPayload Payload => (TPayload)base.Payload;
}
