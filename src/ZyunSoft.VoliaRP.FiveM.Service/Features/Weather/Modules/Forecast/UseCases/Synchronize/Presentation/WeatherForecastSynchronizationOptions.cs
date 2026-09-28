namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.UseCases.Synchronize.Presentation;

/// <summary>
/// Налаштування періодичного запуску синхронізації прогнозу погоди.
/// </summary>
internal sealed class WeatherForecastSynchronizationOptions
{
	internal const string SectionName = "Service:Weather:ForecastSynchronization";

	public TimeSpan Interval { get; set; } = TimeSpan.FromMinutes(15);
}
