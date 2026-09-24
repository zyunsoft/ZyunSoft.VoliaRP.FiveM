using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation.Controllers.Api.FiveM.Server.Polling;

/// <summary>
/// Видає FiveM серверу нові events через захищене API.
/// </summary>
[Route("events/poll")]
public sealed class EventPollingController(IEventRepository eventRepository) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<EventPollModel>> PollAsync(
		[FromBody] EventPollRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IReadOnlyList<Event> events = await eventRepository.PollAsync(
			request.Take,
			DateTimeOffset.UtcNow,
			TimeSpan.FromSeconds(request.LeaseSeconds),
			cancellationToken);

		return Ok(new EventPollModel
		{
			Events = [.. events.Select(EventModel.FromDomain)]
		});
	}
}
