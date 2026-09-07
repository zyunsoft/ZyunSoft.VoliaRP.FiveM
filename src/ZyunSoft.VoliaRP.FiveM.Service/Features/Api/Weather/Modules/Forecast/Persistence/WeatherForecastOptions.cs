namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Persistence;

/// <summary>
/// Налаштування модуля прогнозу погоди.
/// </summary>
internal sealed class WeatherForecastOptions
{
	internal const string SectionName = "Service:Weather:Forecast";

	public int Days { get; set; } = 3;
}
