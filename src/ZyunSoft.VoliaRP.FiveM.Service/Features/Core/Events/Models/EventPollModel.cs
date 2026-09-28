namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Models;

/// <summary>
/// Модель відповіді з подіями, яку можуть використовувати різні представлення.
/// </summary>
public sealed class EventPollModel
{
	public IReadOnlyList<EventModel> Events { get; init; } = [];

	public static EventPollModel FromDomain(IReadOnlyList<Event> events)
	{
		ArgumentNullException.ThrowIfNull(events);

		return new EventPollModel
		{
			Events = [.. events.Select(EventModel.FromDomain)]
		};
	}
}
