namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Presentation.Cleanup;

/// <summary>
/// Налаштування presentation-хоста очищення events.
/// </summary>
internal sealed class EventCleanupOptions
{
	internal const string CleanupIntervalConfigurationKey = "Service:Events:CleanupInterval";

	public TimeSpan CleanupInterval { get; set; }
}
