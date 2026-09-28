using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Poll.Presentation;

/// <summary>
/// Видає FiveM серверу нові events через захищене API.
/// </summary>
[Route("poll")]
public sealed class EventPollingController(EventPollUseCase eventPollUseCase) : EventsControllerBase
{
	[HttpPost]
	public async Task<ActionResult<EventPollModel>> PollAsync(
		[FromBody] EventPollRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IReadOnlyList<Event> events = await eventPollUseCase.ExecuteAsync(
			request.Take,
			TimeSpan.FromSeconds(request.LeaseSeconds),
			cancellationToken);

		return Ok(EventPollModel.FromDomain(events));
	}
}
