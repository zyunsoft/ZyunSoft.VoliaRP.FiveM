using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions;

/// <summary>
/// Репозиторій обмежень країн.
/// </summary>
public interface ICountryRestrictionRepository
{
	/// <summary>
	/// Повертає обмеження країни, якщо воно існує.
	/// </summary>
	Task<CountryRestriction?> GetAsync(
		CountryId countryId,
		CancellationToken cancellationToken = default);
}
