using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling;

/// <summary>Спільний HTTP-клієнт для джерел API Ubilling aerial alerts.</summary>
internal abstract class UbillingAirAlertProvider(HttpClient httpClient) : IAirAlertProvider
{
	protected abstract string Source { get; }

	public abstract string Name { get; }

	public async Task<IReadOnlyList<AirAlertLocation>> FetchAsync(
		CancellationToken cancellationToken = default)
	{
		using HttpResponseMessage response = await httpClient.GetAsync(
			$"?source={Uri.EscapeDataString(Source)}&raw",
			HttpCompletionOption.ResponseHeadersRead,
			cancellationToken);
		_ = response.EnsureSuccessStatusCode();

		await using Stream stream = await response.Content.ReadAsStreamAsync(cancellationToken);
		using JsonDocument document = await JsonDocument.ParseAsync(stream, cancellationToken: cancellationToken);
		return Parse(document.RootElement);
	}

	protected abstract IReadOnlyList<AirAlertLocation> Parse(JsonElement response);
}
