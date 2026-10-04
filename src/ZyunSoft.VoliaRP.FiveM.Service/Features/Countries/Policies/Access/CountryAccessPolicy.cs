using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access;

/// <summary>
/// Перевіряє, чи дозволений доступ для країни.
/// </summary>
public sealed class CountryAccessPolicy(
	IIpQueryRepository ipQueryRepository,
	ICountryRepository countryRepository,
	ICountryRestrictionRepository countryRestrictionRepository)
{
	public async Task EnsureAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ipAddress);

		IpQuery? ipQuery = await ipQueryRepository.FindAsync(ipAddress, cancellationToken);

		CountryCode countryCode;
		try
		{
			countryCode = new CountryCode(ipQuery?.Location?.CountryCode);
		}
		catch (CountryCodeInvalidException)
		{
			return;
		}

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
