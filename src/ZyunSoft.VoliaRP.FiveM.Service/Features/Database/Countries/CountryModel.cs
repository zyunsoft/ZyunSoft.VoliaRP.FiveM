using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries;

/// <summary>
/// Persistence-модель країни з PostgreSQL.
/// </summary>
internal class CountryModel
{
	public long? CountryId { get; init; }

	public required string CountryCode { get; init; }

	internal Country ToDomain()
	{
		return new Country(
			new CountryId(CountryId!.Value),
			new CountryCode(CountryCode));
	}

	internal static CountryModel FromDomain(Country country)
	{
		ArgumentNullException.ThrowIfNull(country);

		return new CountryModel
		{
			CountryId = country.Id.Value,
			CountryCode = country.Code.Value
		};
	}
}
