namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence.Models;

/// <summary>
/// Кешований результат перевірки обмеження країни.
/// </summary>
internal sealed class CountryRestrictionCacheModel : CountryRestrictionModel
{
	public required bool IsRestricted { get; init; }
}
