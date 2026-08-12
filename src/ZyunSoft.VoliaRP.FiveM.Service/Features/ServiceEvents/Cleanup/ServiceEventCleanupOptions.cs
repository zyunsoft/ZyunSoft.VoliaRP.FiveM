namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Cleanup;

/// <summary>
/// Налаштування очищення старих acknowledged service events.
/// </summary>
internal sealed class ServiceEventCleanupOptions
{
	internal const string RetentionConfigurationKey = "ServiceEvents:Retention";
	internal const string CleanupIntervalConfigurationKey = "ServiceEvents:CleanupInterval";

	public TimeSpan Retention { get; set; }

	public TimeSpan CleanupInterval { get; set; }
}
