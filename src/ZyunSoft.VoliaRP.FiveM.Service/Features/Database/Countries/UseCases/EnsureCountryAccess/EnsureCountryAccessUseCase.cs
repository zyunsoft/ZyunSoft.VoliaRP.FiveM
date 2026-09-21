using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess;

/// <summary>
/// Перевіряє, чи дозволений доступ для країни.
/// </summary>
public sealed class EnsureCountryAccessUseCase(
	CountryRepository countryRepository,
	CountryRestrictionRepository countryRestrictionRepository)
{
	public async Task ExecuteAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default)
	{
		Country? country = await countryRepository.GetAsync(countryCode, cancellationToken);
		if (country is null)
		{
			return;
		}

		CountryRestriction? restriction = await countryRestrictionRepository.GetAsync(
			country.Id,
			cancellationToken);
		if (restriction is not null)
		{
			throw new CountryAccessDeniedException(countryCode.Value, restriction.Reason);
		}
	}
}
