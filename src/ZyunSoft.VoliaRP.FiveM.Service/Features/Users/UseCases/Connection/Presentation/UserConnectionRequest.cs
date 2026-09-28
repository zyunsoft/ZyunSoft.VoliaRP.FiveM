using System.Net;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Presentation;

/// <summary>
/// Ідентифікатори гравця для підключення.
/// </summary>
public sealed class UserConnectionRequest
{
	public string? FiveM { get; init; }

	public string License { get; init; } = string.Empty;

	public string? Discord { get; init; }

	public required IPAddress Ip { get; init; }

	internal UserConnectionParameters ToParameters()
	{
		return new UserConnectionParameters(Ip, FiveM, License, Discord);
	}
}
