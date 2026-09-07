using System.Text.Json;

using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

/// <summary>
/// Спільна HTTP-інфраструктура для погодних модулів.
/// </summary>
internal abstract class WeatherApiClient(
	HttpClient httpClient,
	IOptions<WeatherOptions> weatherOptions,
	JsonSerializerOptions serializerOptions)
{
	internal const string BaseAddress = "https://api.weatherapi.com/v1/";

	protected WeatherOptions Options { get; } = weatherOptions.Value;

	protected async Task<TResponse> GetAsync<TResponse>(
		string requestPath,
		CancellationToken cancellationToken = default)
	{
		HttpResponseMessage response;
		try
		{
			response = await httpClient.GetAsync(requestPath, cancellationToken);
		}
		catch (OperationCanceledException exception) when (!cancellationToken.IsCancellationRequested)
		{
			throw new WeatherApiException(
				"Час очікування WeatherAPI вичерпано.",
				isTransient: true,
				innerException: exception);
		}
		catch (HttpRequestException exception)
		{
			throw new WeatherApiException(
				"Не вдалося звернутися до WeatherAPI.",
				isTransient: true,
				innerException: exception);
		}

		using (response)
		{
			if (!response.IsSuccessStatusCode)
			{
				throw new WeatherApiException(
					$"WeatherAPI повернув HTTP {(int)response.StatusCode}.",
					IsTransientStatusCode((int)response.StatusCode),
					GetRetryAfter(response));
			}

			await using Stream content = await response.Content.ReadAsStreamAsync(cancellationToken);
			try
			{
				TResponse? result = await JsonSerializer.DeserializeAsync<TResponse>(
					content,
					serializerOptions,
					cancellationToken);

				return result
					?? throw new WeatherApiException("WeatherAPI повернув порожню відповідь.");
			}
			catch (JsonException exception)
			{
				throw new WeatherApiException(
					"WeatherAPI повернув некоректну відповідь.",
					innerException: exception);
			}
		}
	}

	private static bool IsTransientStatusCode(int statusCode)
	{
		return statusCode is 408 or 425 or 429 or (>= 500 and <= 599);
	}

	private static TimeSpan? GetRetryAfter(HttpResponseMessage response)
	{
		if (response.Headers.RetryAfter?.Delta is TimeSpan delta && delta > TimeSpan.Zero)
		{
			return delta;
		}

		if (response.Headers.RetryAfter?.Date is DateTimeOffset date)
		{
			TimeSpan remaining = date - DateTimeOffset.UtcNow;
			return remaining > TimeSpan.Zero ? remaining : null;
		}

		return null;
	}
}

internal sealed class WeatherApiException(
	string message,
	bool isTransient = false,
	TimeSpan? retryAfter = null,
	Exception? innerException = null)
	: Exception(message, innerException)
{
	public bool IsTransient { get; } = isTransient;

	public TimeSpan? RetryAfter { get; } = retryAfter;
}
