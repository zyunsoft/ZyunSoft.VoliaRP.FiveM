namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Cache;

/// <summary>
/// Налаштування строку життя кешу результатів ipquery.io.
/// </summary>
internal sealed class IpQueryCacheOptions
{
	internal const string SectionName = "Service:IpQuery:Cache";

	public TimeSpan TimeToLive { get; set; } = TimeSpan.FromHours(1);
}
