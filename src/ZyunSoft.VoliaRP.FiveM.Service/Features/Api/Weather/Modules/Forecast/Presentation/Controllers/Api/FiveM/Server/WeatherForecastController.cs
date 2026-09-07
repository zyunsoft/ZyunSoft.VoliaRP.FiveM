using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Повертає FiveM останній прогноз погоди.
/// </summary>
[Route("api/fivem/server/weather/forecast")]
public sealed class WeatherForecastController(IWeatherForecastRepository weatherForecastRepository) : FiveMControllerBase
{
	[HttpGet]
	public async Task<ActionResult<WeatherForecast>> GetAsync(
		CancellationToken cancellationToken)
	{
		WeatherForecast? forecast = await weatherForecastRepository.GetAsync(cancellationToken);
		return forecast is null ? NoContent() : Ok(forecast);
	}
}
