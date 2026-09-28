namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Presentation.Synchronization;

/// <summary>
/// Налаштування presentation-хоста синхронізації поточної погоди.
/// </summary>
internal sealed class WeatherCurrentSynchronizationOptions
{
	internal const string SectionName = "Service:Weather:CurrentSynchronization";

	public TimeSpan Interval { get; set; } = TimeSpan.FromMinutes(1);

	public TimeSpan CacheTimeToLive { get; set; } = TimeSpan.FromMinutes(45);
}
