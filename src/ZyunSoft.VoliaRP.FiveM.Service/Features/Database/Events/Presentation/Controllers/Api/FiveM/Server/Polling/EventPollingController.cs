using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Видає FiveM серверу нові events через захищене API.
/// </summary>
[Route("events/poll")]
public sealed class EventPollingController(IEventRepository eventRepository) : ServerControllerBase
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
			Events = [.. events.Select(EventPollItem.FromDomain)]
		});
	}
}
