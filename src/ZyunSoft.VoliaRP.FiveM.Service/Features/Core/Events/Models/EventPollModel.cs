namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Models;

/// <summary>
/// Модель результату poll-запиту до events.
/// </summary>
public sealed class EventPollModel
{
	public IReadOnlyList<EventModel> Events { get; init; } = [];
}
