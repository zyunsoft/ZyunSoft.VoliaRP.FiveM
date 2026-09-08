using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Values.CountryCode;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Values.CountryCode.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.IpQuery;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess;

/// <summary>
/// Координує визначення країни за IP та перевірку списку заблокованих країн.
/// </summary>
public sealed class CountryAccessWorkflow(
	IpQueryRepository ipQueryRepository,
	BlockedCountryRepository blockedCountryRepository,
	ILogger<CountryAccessWorkflow> logger)
{
	private static readonly Action<ILogger, Exception?> CountryResolutionFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(CountryResolutionFailed)),
		"Не вдалося визначити країну IP-адреси. Перевірку пропущено");
	private static readonly Action<ILogger, string, Exception?> CountryBlockCheckFailed = LoggerMessage.Define<string>(
		LogLevel.Warning,
		new EventId(2, nameof(CountryBlockCheckFailed)),
		"Не вдалося перевірити блокування країни {CountryCode}. Доступ залишено");

	public async Task ExecuteAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ipAddress);

		IpQuery? ipQuery;
		try
		{
			ipQuery = await ipQueryRepository.GetAsync(ipAddress, cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			CountryResolutionFailed(logger, exception);
			return;
		}

		CountryCode countryCode;
		try
		{
			countryCode = new CountryCode(ipQuery?.Location?.CountryCode);
		}
		catch (CountryCodeInvalidException)
		{
			return;
		}

		try
		{
			if (!await blockedCountryRepository.IsBlockedAsync(countryCode, cancellationToken))
			{
				return;
			}
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			CountryBlockCheckFailed(logger, countryCode.Value, exception);
			return;
		}

		throw new BlockedCountryException(countryCode.Value);
	}
}
