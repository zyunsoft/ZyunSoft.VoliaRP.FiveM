using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Data;

/// <summary>
/// Типізовані географічні дані IP-адреси.
/// </summary>
public sealed class IpQueryLocation
{
	[JsonPropertyName("country")]
	public string? Country { get; init; }

	[JsonPropertyName("country_code")]
	public string? CountryCode { get; init; }

	[JsonPropertyName("city")]
	public string? City { get; init; }

	[JsonPropertyName("state")]
	public string? State { get; init; }

	[JsonPropertyName("zipcode")]
	public string? ZipCode { get; init; }

	[JsonPropertyName("latitude")]
	public double? Latitude { get; init; }

	[JsonPropertyName("longitude")]
	public double? Longitude { get; init; }

	[JsonPropertyName("timezone")]
	public string? Timezone { get; init; }

	[JsonPropertyName("localtime")]
	public string? LocalTime { get; init; }
}
