using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Результат poll-запиту до events.
/// </summary>
public sealed class EventPollResponse
{
	public IReadOnlyList<EventPollItem> Events { get; init; } = [];
}

/// <summary>
/// Окрема подія у відповіді poll-запиту.
/// </summary>
public sealed class EventPollItem
{
	public required Guid Id { get; init; }

	public required long Sequence { get; init; }

	public required string Type { get; init; }

	public required object Payload { get; init; }

	public EventContext? Context { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset? LeaseUntil { get; init; }

	public required int AttemptCount { get; init; }

	public static EventPollItem FromDomain(Event @event)
	{
		ArgumentNullException.ThrowIfNull(@event);

		return new EventPollItem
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
}
