using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Повертає FiveM останній погодний профіль.
/// </summary>
[Route("api/fivem/server/weather")]
public sealed class WeatherController(IWeatherSnapshotReader weatherSnapshotReader) : FiveMControllerBase
{
	[HttpGet("current")]
	public async Task<ActionResult<WeatherProfile>> GetCurrentAsync(
		CancellationToken cancellationToken)
	{
		WeatherProfile? profile = await weatherSnapshotReader.GetCurrentAsync(cancellationToken);
		return profile is null ? NoContent() : Ok(profile);
	}
}
