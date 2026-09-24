using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Data;

/// <summary>
/// Ризикові ознаки IP-адреси.
/// </summary>
public sealed class IpQueryRisk
{
	[JsonPropertyName("is_mobile")]
	public bool? IsMobile { get; init; }

	[JsonPropertyName("is_vpn")]
	public bool? IsVpn { get; init; }

	[JsonPropertyName("is_tor")]
	public bool? IsTor { get; init; }

	[JsonPropertyName("is_proxy")]
	public bool? IsProxy { get; init; }

	[JsonPropertyName("is_datacenter")]
	public bool? IsDatacenter { get; init; }

	[JsonPropertyName("risk_score")]
	public int? RiskScore { get; init; }
}
