namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling;

/// <summary>Мережеві параметри API Ubilling.</summary>
internal sealed class UbillingOptions
{
	internal const string SectionName = "Service:AirAlerts:Providers:Ubilling";

	public string BaseAddress { get; set; } = "https://ubilling.net.ua/aerialalerts/";

	public int RequestTimeoutMilliseconds { get; set; } = 5_000;
}
