namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Cleanup;

/// <summary>
/// Налаштування очищення старих acknowledged events.
/// </summary>
internal sealed class EventCleanupOptions
{
	internal const string RetentionConfigurationKey = "Service:Events:Retention";
	internal const string CleanupIntervalConfigurationKey = "Service:Events:CleanupInterval";

	public TimeSpan Retention { get; set; }

	public TimeSpan CleanupInterval { get; set; }
}
