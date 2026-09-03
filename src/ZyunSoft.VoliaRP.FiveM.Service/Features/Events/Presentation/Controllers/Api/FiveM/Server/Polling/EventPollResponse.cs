namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Результат poll-запиту до events.
/// </summary>
public sealed class EventPollResponse
{
	public IReadOnlyList<EventResponse> Events { get; init; } = [];
}
