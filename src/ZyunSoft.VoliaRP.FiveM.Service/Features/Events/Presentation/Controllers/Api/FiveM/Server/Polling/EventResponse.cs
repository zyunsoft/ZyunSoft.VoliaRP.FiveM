using ZyunSoft.VoliaRP.FiveM.Service.Features.Events;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Подія, що повертається FiveM серверу через API.
/// </summary>
public sealed class EventResponse
{
	public required Guid Id { get; init; }

	public required long Sequence { get; init; }

	public required string Type { get; init; }

	public required object Payload { get; init; }

	public EventContext? Context { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset? LeaseUntil { get; init; }

	public required int AttemptCount { get; init; }

	public static EventResponse FromDomain(Event @event)
	{
		ArgumentNullException.ThrowIfNull(@event);

		return new EventResponse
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
