namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence.Models;

/// <summary>
/// Persistence-модель країни з PostgreSQL.
/// </summary>
internal class CountryModel
{
	public long? CountryId { get; init; }

	public required string CountryCode { get; init; }
}
