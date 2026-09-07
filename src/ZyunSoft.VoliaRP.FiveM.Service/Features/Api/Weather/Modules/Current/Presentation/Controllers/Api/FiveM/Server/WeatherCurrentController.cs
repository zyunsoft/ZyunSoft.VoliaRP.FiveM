using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Повертає FiveM останній профіль поточної погоди.
/// </summary>
[Route("api/fivem/server/weather/current")]
public sealed class WeatherCurrentController(IWeatherCurrentRepository weatherCurrentRepository) : FiveMControllerBase
{
	[HttpGet]
	public async Task<ActionResult<WeatherCurrent>> GetAsync(
		CancellationToken cancellationToken)
	{
		WeatherCurrent? current = await weatherCurrentRepository.GetAsync(cancellationToken);
		return current is null ? NoContent() : Ok(current);
	}
}
