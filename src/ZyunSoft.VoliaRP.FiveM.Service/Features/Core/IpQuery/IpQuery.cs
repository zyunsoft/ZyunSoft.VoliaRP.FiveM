using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery;

/// <summary>
/// Результат визначення даних IP-адреси через ipquery.io.
/// </summary>
public sealed class IpQuery
{
	[JsonPropertyName("ip")]
	public string? Ip { get; init; }

	[JsonPropertyName("isp")]
	public IpQueryIsp? Isp { get; init; }

	[JsonPropertyName("location")]
	public IpQueryLocation? Location { get; init; }

	[JsonPropertyName("risk")]
	public IpQueryRisk? Risk { get; init; }
}
