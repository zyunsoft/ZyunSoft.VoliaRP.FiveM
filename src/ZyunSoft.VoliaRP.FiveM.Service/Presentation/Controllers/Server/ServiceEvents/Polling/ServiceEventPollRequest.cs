using System.ComponentModel.DataAnnotations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.ServiceEvents.Polling;

/// <summary>
/// Параметри poll-запиту до журналу service events.
/// </summary>
public sealed class ServiceEventPollRequest
{
	[Range(1, 100)]
	public int Take { get; init; } = 50;

	[Range(1, 300)]
	public int LeaseSeconds { get; init; } = 30;
}
