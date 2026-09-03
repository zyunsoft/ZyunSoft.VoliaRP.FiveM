using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Presentation.Controllers.Api.FiveM.Server.Acknowledgements;

/// <summary>
/// Приймає підтвердження обробки events від FiveM сервера.
/// </summary>
[Route("api/fivem/server/events/ack")]
public sealed class EventAcknowledgementsController(IEventRepository eventRepository) : FiveMControllerBase
{
	[HttpPost]
	public async Task<IActionResult> AcknowledgeAsync(
		[FromBody] EventAckRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		if (!request.EventId.HasValue || request.EventId.Value == Guid.Empty)
		{
			return BadRequest("EventId must be a non-empty GUID.");
		}

		await eventRepository.AcknowledgeAsync(
			request.EventId.Value,
			DateTimeOffset.UtcNow,
			cancellationToken);

		return NoContent();
	}
}
