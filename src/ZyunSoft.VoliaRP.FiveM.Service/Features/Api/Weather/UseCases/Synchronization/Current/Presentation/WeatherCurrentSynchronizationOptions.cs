namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current.Presentation;

/// <summary>
/// Налаштування presentation-хоста синхронізації поточної погоди.
/// </summary>
internal sealed class WeatherCurrentSynchronizationOptions
{
	internal const string SectionName = "Service:Weather:CurrentSynchronization";

	public TimeSpan Interval { get; set; } = TimeSpan.FromMinutes(1);

	public TimeSpan CacheTimeToLive { get; set; } = TimeSpan.FromMinutes(45);
}
