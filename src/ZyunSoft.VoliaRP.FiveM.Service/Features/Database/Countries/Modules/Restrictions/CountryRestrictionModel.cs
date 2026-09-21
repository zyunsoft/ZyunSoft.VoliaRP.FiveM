using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions;

/// <summary>
/// Persistence-модель обмеження країни.
/// </summary>
internal class CountryRestrictionModel
{
	public required long CountryId { get; init; }

	public string? Reason { get; init; }

	internal CountryRestriction ToDomain()
	{
		return new CountryRestriction(new CountryId(CountryId), Reason!);
	}

	internal static CountryRestrictionModel FromDomain(CountryRestriction restriction)
	{
		ArgumentNullException.ThrowIfNull(restriction);

		return new CountryRestrictionModel
		{
			CountryId = restriction.CountryId.Value,
			Reason = restriction.Reason
		};
	}
}
