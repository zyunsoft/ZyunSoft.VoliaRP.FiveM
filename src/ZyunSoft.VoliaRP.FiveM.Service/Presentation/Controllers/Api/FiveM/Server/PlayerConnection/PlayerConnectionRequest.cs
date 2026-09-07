using System.Net;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization.Converters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Ідентифікатори гравця для підключення.
/// </summary>
public sealed class PlayerConnectionRequest
{
	public string? FiveM { get; init; }

	public string License { get; init; } = string.Empty;

	public string? Discord { get; init; }

	[JsonConverter(typeof(IpAddressJsonConverter))]
	public required IPAddress Ip { get; init; }
}
