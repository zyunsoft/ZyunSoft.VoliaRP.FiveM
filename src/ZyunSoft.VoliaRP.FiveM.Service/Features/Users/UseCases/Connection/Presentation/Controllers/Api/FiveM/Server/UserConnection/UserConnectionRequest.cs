using System.Net;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.IpAddresses;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.ExternalIdentifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Presentation.Controllers.Api.FiveM.Server.UserConnection;

/// <summary>
/// Ідентифікатори гравця для підключення.
/// </summary>
public sealed class UserConnectionRequest
{
	public string? FiveM { get; init; }

	public string License { get; init; } = string.Empty;

	public string? Discord { get; init; }

	[JsonConverter(typeof(IpAddressJsonConverter))]
	public required IPAddress Ip { get; init; }

	internal UserConnectionParameters ToParameters()
	{
		return new UserConnectionParameters(
			Ip,
			new UserConnectionExternalIdentifiers(FiveM, License, Discord));
	}
}
