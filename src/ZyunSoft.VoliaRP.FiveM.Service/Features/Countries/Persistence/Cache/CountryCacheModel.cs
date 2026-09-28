using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Cache;

/// <summary>
/// Кешований результат пошуку країни.
/// </summary>
internal sealed class CountryCacheModel : CountryModel
{
	public required bool IsFound { get; init; }

	internal static CountryCacheModel FromDomain(CountryCode countryCode, Country? country)
	{
		return new CountryCacheModel
		{
			CountryCode = countryCode.Value,
			IsFound = country is not null,
			CountryId = country?.Id.Value
		};
	}
}
