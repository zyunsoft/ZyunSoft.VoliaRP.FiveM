namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Cache;

/// <summary>Параметри зберігання останнього валідного знімка.</summary>
internal sealed class AirAlertCacheOptions
{
	internal const string SectionName = "Service:AirAlerts:Cache";

	public TimeSpan TimeToLive { get; set; } = TimeSpan.FromDays(1);
}
