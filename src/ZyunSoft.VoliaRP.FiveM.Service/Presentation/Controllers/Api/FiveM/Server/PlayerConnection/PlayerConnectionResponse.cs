using ZyunSoft.VoliaRP.FiveM.Service.Common.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Результат підготовки користувача до підключення.
/// </summary>
public sealed class PlayerConnectionResponse
{
	public required UserId UserId { get; init; }

	public required IReadOnlyList<CharacterResponse> Characters { get; init; }
}
