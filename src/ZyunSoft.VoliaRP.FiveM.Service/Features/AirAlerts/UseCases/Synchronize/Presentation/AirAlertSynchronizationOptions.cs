namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize.Presentation;

/// <summary>Період оновлення стану повітряних тривог.</summary>
internal sealed class AirAlertSynchronizationOptions
{
	internal const string SectionName = "Service:AirAlerts:Synchronization";

	public TimeSpan Interval { get; set; } = TimeSpan.FromSeconds(10);
}
