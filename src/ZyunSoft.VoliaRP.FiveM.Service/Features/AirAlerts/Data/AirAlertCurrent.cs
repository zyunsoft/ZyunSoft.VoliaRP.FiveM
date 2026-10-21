namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

/// <summary>Останній валідний стан тривог у кеші.</summary>
internal sealed record AirAlertCurrent
{
	public IReadOnlyList<AirAlertLocation> Alerts { get; init; } = [];
}
