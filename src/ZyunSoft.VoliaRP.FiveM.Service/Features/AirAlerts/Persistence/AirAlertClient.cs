using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence;

/// <summary>Послідовно опитує зареєстровані джерела та зберігає останній результат у кеші.</summary>
internal sealed partial class AirAlertClient(
	IEnumerable<IAirAlertProvider> providers,
	AirAlertCache cache,
	ILogger<AirAlertClient> logger) : IAirAlertRepository
{
	private readonly IAirAlertProvider[] registeredProviders = [.. providers];

	public async Task<IReadOnlyList<AirAlertLocation>> FetchLatestAsync(
		CancellationToken cancellationToken = default)
	{
		List<Exception> failures = [];
		foreach (IAirAlertProvider provider in registeredProviders)
		{
			try
			{
				IReadOnlyList<AirAlertLocation> alerts = await provider.FetchAsync(cancellationToken);
				if (alerts.Count == 0)
				{
					throw new AirAlertProviderException(
						$"Джерело {provider.Name} повернуло порожній список повітряних тривог.");
				}

				LogLocationsReceived(logger, provider.Name, alerts.Count);

				return alerts;
			}
			catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
			{
				throw;
			}
			catch (Exception exception) when (IsProviderFailure(exception))
			{
				failures.Add(exception);
				LogProviderFailed(logger, exception, provider.Name);
			}
		}

		throw new AirAlertProviderException(
			$"Жоден із {registeredProviders.Length} зареєстрованих провайдерів не повернув валідний стан тривог.",
			new AggregateException(failures));
	}

	public async Task<IReadOnlyList<AirAlertLocation>?> FindAsync(CancellationToken cancellationToken = default)
	{
		AirAlertCurrent? current = await cache.FindAsync(cancellationToken);
		return current?.Alerts;
	}

	public Task StoreAsync(
		IReadOnlyList<AirAlertLocation> alerts,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(alerts);
		return cache.StoreAsync(new AirAlertCurrent { Alerts = alerts }, cancellationToken);
	}

	private static bool IsProviderFailure(Exception exception)
	{
		return exception is AirAlertProviderException
			or HttpRequestException
			or TaskCanceledException
			or System.Text.Json.JsonException;
	}

	[LoggerMessage(
		EventId = 1,
		Level = LogLevel.Information,
		Message = "Отримано стан повітряних тривог з {source}: локацій {count}.")]
	private static partial void LogLocationsReceived(ILogger logger, string source, int count);

	[LoggerMessage(
		EventId = 2,
		Level = LogLevel.Warning,
		Message = "Джерело {source} не повернуло валідний стан повітряних тривог.")]
	private static partial void LogProviderFailed(ILogger logger, Exception exception, string source);
}
