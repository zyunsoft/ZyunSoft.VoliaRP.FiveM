namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence;

/// <summary>
/// Налаштування events.
/// </summary>
internal sealed class EventOptions
{
	internal const string RetentionConfigurationKey = "Service:Events:Retention";

	public TimeSpan Retention { get; set; }
}
