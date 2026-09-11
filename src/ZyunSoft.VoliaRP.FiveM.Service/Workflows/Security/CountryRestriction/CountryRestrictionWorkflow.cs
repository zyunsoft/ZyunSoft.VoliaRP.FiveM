using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.IpQuery;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction;

/// <summary>
/// Координує визначення країни за IP та перевірку її обмежень.
/// </summary>
public sealed class CountryRestrictionWorkflow(
	IpQueryRepository ipQueryRepository,
	EnsureCountryAccessUseCase ensureCountryAccess,
	ILogger<CountryRestrictionWorkflow> logger)
{
	private static readonly Action<ILogger, Exception?> CountryResolutionFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(CountryResolutionFailed)),
		"Не вдалося визначити країну IP-адреси. Перевірку пропущено");
	private static readonly Action<ILogger, string, Exception?> CountryRestrictionCheckFailed = LoggerMessage.Define<string>(
		LogLevel.Warning,
		new EventId(2, nameof(CountryRestrictionCheckFailed)),
		"Не вдалося перевірити обмеження країни {CountryCode}. Доступ залишено");

	public async Task ExecuteAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ipAddress);

		IpQuery? ipQuery;
		try
		{
			ipQuery = await ipQueryRepository.FindAsync(ipAddress, cancellationToken);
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
			await ensureCountryAccess.ExecuteAsync(countryCode, cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (CountryAccessDeniedException)
		{
			throw;
		}
		catch (Exception exception)
		{
			CountryRestrictionCheckFailed(logger, countryCode.Value, exception);
			return;
		}
	}
}
