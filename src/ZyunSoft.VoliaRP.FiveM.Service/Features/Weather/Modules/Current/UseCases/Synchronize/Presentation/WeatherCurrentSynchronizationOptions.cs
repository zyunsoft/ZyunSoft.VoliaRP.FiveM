namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize.Presentation;

/// <summary>
/// Налаштування періодичного запуску синхронізації поточної погоди.
/// </summary>
internal sealed class WeatherCurrentSynchronizationOptions
{
	internal const string SectionName = "Service:Weather:CurrentSynchronization";

	public TimeSpan Interval { get; set; } = TimeSpan.FromMinutes(1);
}
