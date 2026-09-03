using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Результат підготовки користувача до підключення.
/// </summary>
public sealed class PlayerConnectionResponse
{
	public required UserId UserId { get; init; }
}
