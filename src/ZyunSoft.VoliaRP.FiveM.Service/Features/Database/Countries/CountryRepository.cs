using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries;

/// <summary>
/// Репозиторій довідника країн.
/// </summary>
public abstract class CountryRepository
{
	/// <summary>
	/// Повертає країну за ISO-кодом.
	/// </summary>
	public abstract Task<Country?> GetAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default);
}
