namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence;

/// <summary>
/// Налаштування HTTP-клієнта ipquery.io.
/// </summary>
internal sealed class IpQueryHttpClientOptions
{
	internal const string SectionName = "Service:IpQuery:HttpClient";

	public int RequestTimeoutMilliseconds { get; set; } = 3000;
}
