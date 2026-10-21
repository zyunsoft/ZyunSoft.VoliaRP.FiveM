using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

/// <summary>Адміністративна локація та її поточний стан повітряної тривоги.</summary>
public sealed record AirAlertLocation
{
	public const string NoAlertType = "none";
	public const string YellowAlertType = "yellow";
	public const string RedAlertType = "red";

	[JsonPropertyName("name")]
	public string Name { get; init; } = string.Empty;

	[JsonPropertyName("alertType")]
	public required string AlertType { get; init; }
}
