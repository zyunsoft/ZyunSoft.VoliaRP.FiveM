namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Models;

/// <summary>
/// Кешований результат визначення країни за IP.
/// </summary>
internal sealed class IpCountryCacheModel
{
	public required string IpHash { get; init; }

	public string? CountryCode { get; init; }
}
