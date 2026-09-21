using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions;

/// <summary>
/// Репозиторій обмежень країн.
/// </summary>
public abstract class CountryRestrictionRepository
{
	/// <summary>
	/// Повертає обмеження країни, якщо воно існує.
	/// </summary>
	public abstract Task<CountryRestriction?> GetAsync(
		CountryId countryId,
		CancellationToken cancellationToken = default);
}
