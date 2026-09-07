using System.ComponentModel.DataAnnotations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Параметри poll-запиту до журналу events.
/// </summary>
public sealed class EventPollRequest
{
	[Range(1, 100)]
	public int Take { get; init; } = 50;

	[Range(1, 300)]
	public int LeaseSeconds { get; init; } = 30;
}
