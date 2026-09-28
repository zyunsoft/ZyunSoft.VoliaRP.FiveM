namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence;

/// <summary>
/// Налаштування events.
/// </summary>
internal sealed class EventOptions
{
	internal const string SectionName = "Service:Events";
	internal const string RetentionConfigurationKey = SectionName + ":Retention";

	public TimeSpan Retention { get; set; }
}
