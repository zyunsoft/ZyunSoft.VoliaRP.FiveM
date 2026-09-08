using ZyunSoft.VoliaRP.FiveM.Service.Common.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Результат підготовки користувача до підключення.
/// </summary>
public sealed class PlayerConnectionResponse
{
	public required UserId UserId { get; init; }
}
