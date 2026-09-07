namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.Cleanup;

/// <summary>
/// Налаштування очищення notification events.
/// </summary>
internal sealed class EventCleanupOptions
{
	internal const string RetentionConfigurationKey = "Service:Events:Retention";
	internal const string CleanupIntervalConfigurationKey = "Service:Events:CleanupInterval";

	public TimeSpan Retention { get; set; }

	public TimeSpan CleanupInterval { get; set; }
}
