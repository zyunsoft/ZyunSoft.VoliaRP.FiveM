using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Presentation;

/// <summary>
/// Повертає FiveM останній прогноз погоди.
/// </summary>
public sealed class WeatherForecastController(IWeatherForecastRepository weatherForecastRepository) : WeatherControllerBase
{
	[HttpGet("forecast")]
	public async Task<ActionResult<WeatherForecast>> GetAsync(
		CancellationToken cancellationToken)
	{
		WeatherForecast? forecast = await weatherForecastRepository.FindAsync(cancellationToken);
		return forecast is null ? NoContent() : Ok(forecast);
	}
}
