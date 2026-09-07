namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.IpQuery.Persistence;

/// <summary>
/// Кешований результат визначення країни за IP.
/// </summary>
internal sealed class IpQueryCacheModel
{
	public required string IpHash { get; init; }

	public IpQuery? Data { get; init; }
}
