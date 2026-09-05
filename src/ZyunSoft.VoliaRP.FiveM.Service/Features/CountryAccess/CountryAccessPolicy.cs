namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;

/// <summary>
/// Застосовує політику доступу за країною IP-адреси.
/// </summary>
public sealed class CountryAccessPolicy(
	CountryResolver countryResolver,
	BlockedCountryRepository blockedCountryRepository,
	ILogger<CountryAccessPolicy> logger)
{
	private static readonly Action<ILogger, Exception?> CountryResolutionFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(1, nameof(CountryResolutionFailed)),
		"Не вдалося визначити країну IP-адреси. Перевірку пропущено");
	private static readonly Action<ILogger, string, Exception?> CountryBlockCheckFailed = LoggerMessage.Define<string>(
		LogLevel.Warning,
		new EventId(2, nameof(CountryBlockCheckFailed)),
		"Не вдалося перевірити блокування країни {CountryCode}. Доступ залишено");

	/// <summary>
	/// Перевіряє доступ. Збій геолокації або сховища не блокує запит.
	/// </summary>
	public async Task<CountryAccessResult> CheckAsync(
		string? ipAddress,
		CancellationToken cancellationToken = default)
	{
		string? countryCode;
		try
		{
			countryCode = await countryResolver.ResolveAsync(ipAddress, cancellationToken);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			CountryResolutionFailed(logger, exception);

			return new CountryAccessResult(null, false);
		}

		if (countryCode is null)
		{
			return new CountryAccessResult(null, false);
		}

		try
		{
			var isBlocked = await blockedCountryRepository.IsBlockedAsync(countryCode, cancellationToken);
			return new CountryAccessResult(countryCode, isBlocked);
		}
		catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
		{
			throw;
		}
		catch (Exception exception)
		{
			CountryBlockCheckFailed(logger, countryCode, exception);

			return new CountryAccessResult(countryCode, false);
		}
	}
}
