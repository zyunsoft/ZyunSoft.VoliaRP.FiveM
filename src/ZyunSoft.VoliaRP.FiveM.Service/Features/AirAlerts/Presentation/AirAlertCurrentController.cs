using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Presentation;

/// <summary>Повертає серверу FiveM останній кешований стан тривог за локаціями.</summary>
[Route("air-alerts")]
public sealed class AirAlertCurrentController(IAirAlertRepository airAlertRepository) : ServerControllerBase
{
	[HttpGet("current")]
	public async Task<ActionResult<IReadOnlyList<AirAlertLocation>>> GetAsync(
		CancellationToken cancellationToken)
	{
		IReadOnlyList<AirAlertLocation>? locations = await airAlertRepository.FindAsync(cancellationToken);
		return locations is null ? NoContent() : Ok(locations);
	}
}
