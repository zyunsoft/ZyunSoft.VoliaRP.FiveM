namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Cleanup.Presentation;

/// <summary>
/// Налаштування періодичності очищення подій.
/// </summary>
internal sealed class EventCleanupOptions
{
	internal const string SectionName = "Service:Events";
	internal const string CleanupIntervalConfigurationKey = SectionName + ":CleanupInterval";

	public TimeSpan CleanupInterval { get; set; }
}
