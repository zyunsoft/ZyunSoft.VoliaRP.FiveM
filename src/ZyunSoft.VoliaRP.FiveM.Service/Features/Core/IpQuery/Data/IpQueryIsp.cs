using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Data;

/// <summary>
/// Дані інтернет-провайдера IP-адреси.
/// </summary>
public sealed class IpQueryIsp
{
	[JsonPropertyName("asn")]
	public string? Asn { get; init; }

	[JsonPropertyName("org")]
	public string? Organization { get; init; }

	[JsonPropertyName("isp")]
	public string? Provider { get; init; }
}
