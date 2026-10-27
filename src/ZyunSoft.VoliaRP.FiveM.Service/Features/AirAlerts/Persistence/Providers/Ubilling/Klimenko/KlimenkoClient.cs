using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Klimenko;

/// <summary>Отримує області й райони з джерела Vadym Klymenko через Ubilling.</summary>
internal sealed class KlimenkoClient(HttpClient httpClient) : UbillingAirAlertProvider(httpClient)
{
	protected override string Source => "klimenko";

	public override string Name => "Vadym Klymenko API";

	protected override IReadOnlyList<AirAlertLocation> Parse(JsonElement response)
	{
		JsonElement regions = response.GetRawObject();
		Dictionary<string, AirAlertLocation> locations = new(StringComparer.OrdinalIgnoreCase);

		foreach (JsonProperty region in regions.EnumerateObject())
		{
			var regionName = region.Name.Trim();
			if (regionName.Length == 0 || region.Value.ValueKind != JsonValueKind.Object)
			{
				throw new AirAlertProviderException("Klymenko повернув некоректний запис області.");
			}

			locations.MergeByName(new AirAlertLocation
			{
				Name = regionName,
				AlertType = region.Value.GetAlertTypeOrNone("alert_level"),
			});

			if (!region.Value.TryGetProperty("districts", out JsonElement districts))
			{
				throw new AirAlertProviderException($"У Klymenko немає списку районів для '{regionName}'.");
			}

			if (districts.ValueKind == JsonValueKind.Array && districts.GetArrayLength() == 0)
			{
				continue;
			}

			if (districts.ValueKind != JsonValueKind.Object)
			{
				throw new AirAlertProviderException(
					$"Список районів для '{regionName}' має бути об'єктом або порожнім масивом.");
			}

			foreach (JsonProperty district in districts.EnumerateObject())
			{
				var districtName = district.Name.Trim();
				if (districtName.Length == 0 || district.Value.ValueKind != JsonValueKind.Object)
				{
					throw new AirAlertProviderException($"Klymenko повернув некоректний район області '{regionName}'.");
				}

				var districtAlertType = district.Value.GetAlertTypeOrNone("alert_level");
				locations.MergeByName(new AirAlertLocation
				{
					Name = $"{regionName} / {districtName}",
					AlertType = districtAlertType,
				});

				// A region selection includes alerts in its districts, even when
				// the provider has not declared a region-wide alert.
				locations.MergeByName(new AirAlertLocation
				{
					Name = regionName,
					AlertType = districtAlertType,
				});
			}
		}

		if (locations.Count == 0)
		{
			throw new AirAlertProviderException("Klymenko повернув порожній список областей.");
		}

		return locations.ToOrderedList();
	}
}
