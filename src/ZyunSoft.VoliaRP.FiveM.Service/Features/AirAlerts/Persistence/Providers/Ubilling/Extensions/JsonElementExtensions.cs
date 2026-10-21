using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Extensions;

/// <summary>Читає конверт Ubilling і рівні тривог з JSON.</summary>
internal static class JsonElementExtensions
{
	internal static JsonElement GetRawObject(this JsonElement response)
	{
		if (response.ValueKind != JsonValueKind.Object
			|| !response.TryGetProperty("raw", out JsonElement raw)
			|| raw.ValueKind != JsonValueKind.Object)
		{
			throw new AirAlertProviderException("Ubilling повернув некоректний об'єкт raw.");
		}

		return raw;
	}

	internal static string GetAlertTypeOrNone(this JsonElement element, string propertyName)
	{
		if (element.ValueKind != JsonValueKind.Object || !element.TryGetProperty(propertyName, out JsonElement value))
		{
			throw new AirAlertProviderException($"У відповіді немає поля '{propertyName}'.");
		}

		if (value.ValueKind == JsonValueKind.Null)
		{
			return AirAlertLocation.NoAlertType;
		}

		if (value.ValueKind != JsonValueKind.String || string.IsNullOrWhiteSpace(value.GetString()))
		{
			throw new AirAlertProviderException($"Поле '{propertyName}' має бути рівнем тривоги або null.");
		}

		var alertType = value.GetString()!.Trim().ToLowerInvariant();
		return alertType switch
		{
			AirAlertLocation.RedAlertType => AirAlertLocation.RedAlertType,
			AirAlertLocation.YellowAlertType => AirAlertLocation.YellowAlertType,
			_ => throw new AirAlertProviderException($"Невідомий рівень тривоги '{alertType}'."),
		};
	}
}
