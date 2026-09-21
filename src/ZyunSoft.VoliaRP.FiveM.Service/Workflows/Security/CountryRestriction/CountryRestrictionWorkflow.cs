using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.IpQuery;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction;

/// <summary>
/// Координує визначення країни за IP та перевірку її обмежень.
/// </summary>
public sealed class CountryRestrictionWorkflow(
	IpQueryRepository ipQueryRepository,
	EnsureCountryAccessUseCase ensureCountryAccess)
{
	public async Task ExecuteAsync(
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

		await ensureCountryAccess.ExecuteAsync(countryCode, cancellationToken);
	}
}
