using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Models;

/// <summary>
/// Модель event для persistence та видачі через API.
/// </summary>
public sealed class EventModel
{
	public required Guid Id { get; init; }

	public required long Sequence { get; init; }

	public required string Type { get; init; }

	public required object Payload { get; init; }

	public object? Context { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset? LeaseUntil { get; init; }

	public required int AttemptCount { get; init; }

	public static EventModel FromDomain(Event @event)
	{
		ArgumentNullException.ThrowIfNull(@event);

		return new EventModel
		{
			Id = @event.Id,
			Sequence = @event.Sequence,
			Type = @event.Type,
			Payload = @event.Payload,
			Context = @event.Context,
			CreatedAt = @event.CreatedAt,
			LeaseUntil = @event.LeaseUntil,
			AttemptCount = @event.AttemptCount
		};
	}

	internal Event<IEventPayload> ToDomain(EventSerializer serializer)
	{
		ArgumentNullException.ThrowIfNull(serializer);

		if (Payload is not string serializedPayload)
		{
			throw new InvalidOperationException("Event model payload must be serialized JSON when restoring from persistence.");
		}

		var serializedContext = Context switch
		{
			null => null,
			string value => value,
			_ => throw new InvalidOperationException("Event model context must be serialized JSON when restoring from persistence.")
		};
		IEventPayload payload = serializer.Deserialize(Type, serializedPayload);
		EventContext? context = serializer.DeserializeContext(serializedContext);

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
