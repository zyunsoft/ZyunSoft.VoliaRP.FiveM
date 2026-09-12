using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events;

/// <summary>
/// Persistence-модель рядка event із PostgreSQL.
/// </summary>
internal sealed class EventModel
{
	public required Guid Id { get; init; }

	public required long Sequence { get; init; }

	public required string Type { get; init; }

	public required string Payload { get; init; }

	public string? Context { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset? LeaseUntil { get; init; }

	public required int AttemptCount { get; init; }

	internal static EventModel FromDomain(Event @event, EventSerializer serializer)
	{
		ArgumentNullException.ThrowIfNull(@event);
		ArgumentNullException.ThrowIfNull(serializer);

		return new EventModel
		{
			Id = @event.Id,
			Sequence = @event.Sequence,
			Type = @event.Type,
			Payload = serializer.Serialize(@event.Payload),
			Context = serializer.SerializeContext(@event.Context),
			CreatedAt = @event.CreatedAt,
			LeaseUntil = @event.LeaseUntil,
			AttemptCount = @event.AttemptCount
		};
	}

	public Event<IEventPayload> ToDomain(EventSerializer serializer)
	{
		ArgumentNullException.ThrowIfNull(serializer);

		IEventPayload payload = serializer.Deserialize(Type, Payload);
		EventContext? context = serializer.DeserializeContext(Context);

		return Event.Restore(
			id: Id,
			sequence: Sequence,
			type: Type,
			payload: payload,
			context: context,
			createdAt: CreatedAt,
			leaseUntil: LeaseUntil,
			attemptCount: AttemptCount);
	}
}
