using System.Net;
using System.Text.Json;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence;

/// <summary>
/// HTTP-реалізація клієнта ipquery.io.
/// </summary>
internal sealed class IpQueryHttpClient(
	HttpClient httpClient,
	IpQueryCache cache,
	JsonSerializerOptions serializerOptions,
	ILogger<IpQueryHttpClient> logger) : IpQueryRepository
{
	internal const string BaseAddress = "https://api.ipquery.io/";

	internal static readonly TimeSpan RequestTimeout = TimeSpan.FromSeconds(3);

	private static readonly Action<ILogger, int, Exception?> IpQueryReturnedError = LoggerMessage.Define<int>(
		LogLevel.Warning,
		new EventId(1, nameof(IpQueryReturnedError)),
		"ipquery повернув HTTP {StatusCode}. Перевірку країни пропущено");
	private static readonly Action<ILogger, Exception?> IpQueryTimedOut = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(2, nameof(IpQueryTimedOut)),
		"Час очікування ipquery вичерпано. Перевірку країни пропущено");
	private static readonly Action<ILogger, Exception?> IpQueryRequestFailed = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(3, nameof(IpQueryRequestFailed)),
		"Не вдалося звернутися до ipquery. Перевірку країни пропущено");
	private static readonly Action<ILogger, Exception?> IpQueryResponseInvalid = LoggerMessage.Define(
		LogLevel.Warning,
		new EventId(4, nameof(IpQueryResponseInvalid)),
		"ipquery повернув некоректну відповідь. Перевірку країни пропущено");

	public override async Task<IpQuery?> FindAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(ipAddress);

		IpQueryCacheModel? cachedModel = await cache.FindAsync(ipAddress, cancellationToken);
		if (cachedModel is not null)
		{
			return cachedModel.Data;
		}

		try
		{
			using HttpResponseMessage response = await httpClient.GetAsync(
				Uri.EscapeDataString(ipAddress.ToString()),
				cancellationToken);

			if (!response.IsSuccessStatusCode)
			{
				IpQueryReturnedError(logger, (int)response.StatusCode, null);
				return null;
			}

			await using Stream content = await response.Content.ReadAsStreamAsync(cancellationToken);
			IpQuery? queryResponse = await JsonSerializer.DeserializeAsync<IpQuery>(
				content,
				serializerOptions,
				cancellationToken);

			await cache.StoreAsync(ipAddress, queryResponse, cancellationToken);
			return queryResponse;
		}
		catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested)
		{
			IpQueryTimedOut(logger, null);
			return null;
		}
		catch (HttpRequestException exception)
		{
			IpQueryRequestFailed(logger, exception);
			return null;
		}
		catch (JsonException exception)
		{
			IpQueryResponseInvalid(logger, exception);
			return null;
		}
	}
}
