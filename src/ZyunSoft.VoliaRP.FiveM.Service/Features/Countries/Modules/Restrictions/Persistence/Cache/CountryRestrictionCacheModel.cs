using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Cache;

/// <summary>
/// Кешований результат перевірки обмеження країни.
/// </summary>
internal sealed class CountryRestrictionCacheModel : CountryRestrictionModel
{
	public required bool IsRestricted { get; init; }

	internal static CountryRestrictionCacheModel FromDomain(
		CountryId countryId,
		CountryRestriction? restriction)
	{
		return new CountryRestrictionCacheModel
		{
			CountryId = countryId.Value,
			IsRestricted = restriction is not null,
			Reason = restriction?.Reason
		};
	}
}
