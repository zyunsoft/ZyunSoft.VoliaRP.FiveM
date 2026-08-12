using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.ServiceEvents.Acknowledgements;

/// <summary>
/// Приймає підтвердження обробки service events від FiveM сервера.
/// </summary>
[Route("api/server/service-events/ack")]
public sealed class ServiceEventAcknowledgementsController(IServiceEventRepository serviceEventRepository) : ServerControllerBase
{
	[HttpPost]
	public async Task<IActionResult> AcknowledgeAsync(
		[FromBody] ServiceEventAckRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		if (!request.EventId.HasValue || request.EventId.Value == Guid.Empty)
		{
			return BadRequest("EventId must be a non-empty GUID.");
		}

		await serviceEventRepository.AcknowledgeAsync(
			request.EventId.Value,
			DateTimeOffset.UtcNow,
			cancellationToken);

		return NoContent();
	}
}
