using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Видає FiveM серверу нові events через захищене API.
/// </summary>
[Route("api/fivem/server/events/poll")]
public sealed class EventPollingController(IEventRepository eventRepository) : FiveMControllerBase
{
	[HttpPost]
	public async Task<ActionResult<EventPollResponse>> PollAsync(
		[FromBody] EventPollRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IReadOnlyList<Event> events = await eventRepository.PollAsync(
			request.Take,
			DateTimeOffset.UtcNow,
			TimeSpan.FromSeconds(request.LeaseSeconds),
			cancellationToken);

		return Ok(new EventPollResponse
		{
			Events = [.. events.Select(EventResponse.FromDomain)]
		});
	}
}
