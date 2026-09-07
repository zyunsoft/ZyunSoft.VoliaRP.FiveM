namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Persistence;

/// <summary>
/// Кешований результат перевірки країни у списку блокування.
/// </summary>
internal sealed class BlockedCountryCacheModel
{
	public required string CountryCode { get; init; }

	public required bool IsBlocked { get; init; }
}
