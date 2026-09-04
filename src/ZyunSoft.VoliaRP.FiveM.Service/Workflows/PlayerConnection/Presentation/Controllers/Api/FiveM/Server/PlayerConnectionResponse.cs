using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Presentation.Controllers.Api.FiveM.Server;

/// <summary>
/// Результат підготовки користувача до підключення.
/// </summary>
public sealed class PlayerConnectionResponse
{
	public required UserId UserId { get; init; }

	public required StateSnapshot<UserId> State { get; init; }
}
