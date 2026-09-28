using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Acknowledge.Presentation;

/// <summary>
/// Приймає від FiveM сервера підтвердження обробки події.
/// </summary>
public sealed class EventAcknowledgementsController(EventAcknowledgeUseCase eventAcknowledgeUseCase) : EventsControllerBase
{
	[HttpDelete("{eventId:guid}")]
	public async Task<IActionResult> AcknowledgeAsync(
		[FromRoute] Guid eventId,
		CancellationToken cancellationToken)
	{
		await eventAcknowledgeUseCase.ExecuteAsync(
			eventId,
			cancellationToken);

		return NoContent();
	}
}
