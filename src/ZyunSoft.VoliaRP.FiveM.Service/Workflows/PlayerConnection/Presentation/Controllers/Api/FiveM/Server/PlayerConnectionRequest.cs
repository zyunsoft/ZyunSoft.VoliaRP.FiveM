namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Ідентифікатори гравця для підключення.
/// </summary>
public sealed class PlayerConnectionRequest
{
	public string? FiveM { get; init; }

	public string License { get; init; } = string.Empty;

	public string? Discord { get; init; }

	public string Ip { get; init; } = string.Empty;
}
