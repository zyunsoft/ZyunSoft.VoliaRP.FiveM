using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Presentation;

/// <summary>
/// Повертає FiveM останній профіль поточної погоди.
/// </summary>
public sealed class WeatherCurrentController(WeatherCurrentResolver weatherCurrentResolver) : WeatherControllerBase
{
	[HttpGet("current")]
	public async Task<ActionResult<WeatherCurrent>> GetAsync(
		CancellationToken cancellationToken)
	{
		WeatherCurrent current = await weatherCurrentResolver.ResolveAsync(cancellationToken);
		return Ok(current);
	}
}
