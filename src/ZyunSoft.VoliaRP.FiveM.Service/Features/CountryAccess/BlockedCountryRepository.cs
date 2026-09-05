namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;

/// <summary>
/// Репозиторій списку заблокованих країн.
/// </summary>
public abstract class BlockedCountryRepository
{
	/// <summary>
	/// Перевіряє, чи країна є заблокованою.
	/// </summary>
	public abstract Task<bool> IsBlockedAsync(
		string countryCode,
		CancellationToken cancellationToken = default);
}
