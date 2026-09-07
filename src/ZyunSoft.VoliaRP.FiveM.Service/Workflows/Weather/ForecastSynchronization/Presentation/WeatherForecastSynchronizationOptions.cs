namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.ForecastSynchronization.Presentation;

/// <summary>
/// Налаштування presentation-хоста синхронізації прогнозу погоди.
/// </summary>
internal sealed class WeatherForecastSynchronizationOptions
{
	internal const string SectionName = "Service:Weather:ForecastSynchronization";

	public TimeSpan Interval { get; set; } = TimeSpan.FromMinutes(15);

	public TimeSpan CacheTimeToLive { get; set; } = TimeSpan.FromHours(1);
}
