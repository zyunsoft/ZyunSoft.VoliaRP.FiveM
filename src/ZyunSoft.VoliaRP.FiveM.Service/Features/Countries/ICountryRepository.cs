using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries;

/// <summary>
/// Репозиторій довідника країн.
/// </summary>
public interface ICountryRepository
{
	/// <summary>
	/// Повертає країну за ISO-кодом.
	/// </summary>
	Task<Country?> GetAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default);
}
