using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Повертає FiveM останній прогноз погоди.
/// </summary>
[Route("weather/forecast")]
public sealed class WeatherForecastController(IWeatherForecastRepository weatherForecastRepository) : ServerControllerBase
{
	[HttpGet]
	public async Task<ActionResult<WeatherForecast>> GetAsync(
		CancellationToken cancellationToken)
	{
		WeatherForecast? forecast = await weatherForecastRepository.FindAsync(cancellationToken);
		return forecast is null ? NoContent() : Ok(forecast);
	}
}
