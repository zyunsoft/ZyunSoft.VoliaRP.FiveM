using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Presentation.Controllers.Api.FiveM.Server.Acknowledgements;

/// <summary>
/// Приймає підтвердження обробки events від FiveM сервера.
/// </summary>
[Route("api/fivem/server/events")]
public sealed class EventAcknowledgementsController(IEventRepository eventRepository) : FiveMControllerBase
{
	[HttpDelete("{eventId:guid}")]
	public async Task<IActionResult> AcknowledgeAsync(
		[FromRoute] Guid eventId,
		CancellationToken cancellationToken)
	{
		await eventRepository.AcknowledgeAsync(
			eventId,
			cancellationToken);

		return NoContent();
	}
}
