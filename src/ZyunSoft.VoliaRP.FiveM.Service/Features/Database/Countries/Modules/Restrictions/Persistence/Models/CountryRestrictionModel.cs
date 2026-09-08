namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence.Models;

/// <summary>
/// Persistence-модель обмеження країни.
/// </summary>
internal class CountryRestrictionModel
{
	public required long CountryId { get; init; }

	public string? Reason { get; init; }
}
