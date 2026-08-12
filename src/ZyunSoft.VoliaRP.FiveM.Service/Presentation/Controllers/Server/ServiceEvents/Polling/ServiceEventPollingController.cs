using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.ServiceEvents.Polling;

/// <summary>
/// Видає FiveM серверу нові service events через захищене API.
/// </summary>
[Route("api/server/service-events/poll")]
public sealed class ServiceEventPollingController(IServiceEventRepository serviceEventRepository) : ServerControllerBase
{
	[HttpPost]
	public async Task<ActionResult<ServiceEventPollResponse>> PollAsync(
		[FromBody] ServiceEventPollRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		IReadOnlyList<ServiceEvent> serviceEvents = await serviceEventRepository.PollAsync(
			request.Take,
			DateTimeOffset.UtcNow,
			TimeSpan.FromSeconds(request.LeaseSeconds),
			cancellationToken);

		return Ok(new ServiceEventPollResponse
		{
			Events = [.. serviceEvents.Select(ServiceEventResponse.FromDomain)]
		});
	}
}
