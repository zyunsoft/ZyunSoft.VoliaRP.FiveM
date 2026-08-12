namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.ServiceEvents.Polling;

/// <summary>
/// Результат poll-запиту до service events.
/// </summary>
public sealed class ServiceEventPollResponse
{
	public IReadOnlyList<ServiceEventResponse> Events { get; init; } = [];
}
