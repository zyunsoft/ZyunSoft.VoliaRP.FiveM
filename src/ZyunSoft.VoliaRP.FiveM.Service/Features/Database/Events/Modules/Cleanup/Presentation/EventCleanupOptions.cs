namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup.Presentation;

/// <summary>
/// Налаштування presentation-хоста очищення events.
/// </summary>
internal sealed class EventCleanupOptions
{
	internal const string CleanupIntervalConfigurationKey = "Service:Events:CleanupInterval";

	public TimeSpan CleanupInterval { get; set; }
}
