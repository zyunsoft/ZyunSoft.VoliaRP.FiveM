using System.Net;
using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.IpQuery;

/// <summary>
/// Визначає країну через ipquery.io.
/// </summary>
internal sealed class IpQueryCountryResolver(
	HttpClient httpClient,
	IpCountryCache cache,
	JsonSerializerOptions serializerOptions,
	ILogger<IpQueryCountryResolver> logger) : CountryResolver
{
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

	public override async Task<string?> ResolveAsync(
		string? ipAddress,
		CancellationToken cancellationToken = default)
	{
		var normalizedIpAddress = NormalizeIpAddress(ipAddress);
		if (normalizedIpAddress is null)
		{
			return null;
		}

		IpCountryCacheModel? cachedModel = await cache.FindAsync(normalizedIpAddress, cancellationToken);
		if (cachedModel is not null)
		{
			return cachedModel.CountryCode;
		}

		try
		{
			using HttpResponseMessage response = await httpClient.GetAsync(
				Uri.EscapeDataString(normalizedIpAddress),
				cancellationToken);

			if (!response.IsSuccessStatusCode)
			{
				IpQueryReturnedError(logger, (int)response.StatusCode, null);
				return null;
			}

			await using Stream content = await response.Content.ReadAsStreamAsync(cancellationToken);
			IpQueryResponse? queryResponse = await JsonSerializer.DeserializeAsync<IpQueryResponse>(
				content,
				serializerOptions,
				cancellationToken);

			var countryCode = CountryCode.Normalize(queryResponse?.Location?.CountryCode);
			await cache.StoreAsync(normalizedIpAddress, countryCode, cancellationToken);
			return countryCode;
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

	private static string? NormalizeIpAddress(string? value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			return null;
		}

		var candidate = value.Trim();
		if (IPAddress.TryParse(candidate, out IPAddress? parsedIpAddress))
		{
			return parsedIpAddress.ToString();
		}

		if (candidate.StartsWith('['))
		{
			var closingBracketIndex = candidate.IndexOf(']');
			if (closingBracketIndex > 1
				&& IPAddress.TryParse(candidate[1..closingBracketIndex], out parsedIpAddress))
			{
				return parsedIpAddress.ToString();
			}
		}

		var separatorIndex = candidate.LastIndexOf(':');
		if (separatorIndex > 0
			&& separatorIndex == candidate.IndexOf(':')
			&& IPAddress.TryParse(candidate[..separatorIndex], out parsedIpAddress))
		{
			return parsedIpAddress.ToString();
		}

		return null;
	}

	private sealed class IpQueryResponse
	{
		public IpQueryLocation? Location { get; init; }
	}

	private sealed class IpQueryLocation
	{
		[JsonPropertyName("country_code")]
		public string? CountryCode { get; init; }
	}
}
