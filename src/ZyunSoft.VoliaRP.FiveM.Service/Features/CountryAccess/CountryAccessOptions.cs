namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;

/// <summary>
/// Налаштування перевірки доступу за країною.
/// </summary>
internal sealed class CountryAccessOptions
{
	internal const string SectionName = "Service:CountryAccess";

	public string IpQueryBaseAddress { get; set; } = "https://api.ipquery.io/";

	public int IpQueryTimeoutMilliseconds { get; set; } = 3000;

	public TimeSpan IpCountryCacheTimeToLive { get; set; } = TimeSpan.FromHours(1);

	public TimeSpan BlockedCountryCacheTimeToLive { get; set; } = TimeSpan.FromMinutes(5);
}
