namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Cache;

/// <summary>
/// Налаштування строку життя кешу прогнозу погоди.
/// </summary>
internal sealed class WeatherForecastCacheOptions
{
	internal const string SectionName = "Service:Weather:ForecastCache";

	public TimeSpan TimeToLive { get; set; } = TimeSpan.FromHours(1);
}
