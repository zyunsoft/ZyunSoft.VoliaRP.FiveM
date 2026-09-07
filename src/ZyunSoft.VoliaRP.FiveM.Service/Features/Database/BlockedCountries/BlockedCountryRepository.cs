using ZyunSoft.VoliaRP.FiveM.Service.Common.Values.CountryCode;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries;

/// <summary>
/// Репозиторій списку заблокованих країн.
/// </summary>
public abstract class BlockedCountryRepository
{
	/// <summary>
	/// Перевіряє, чи країна є заблокованою.
	/// </summary>
	public abstract Task<bool> IsBlockedAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default);
}
