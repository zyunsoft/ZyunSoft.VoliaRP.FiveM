using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get.Presentation.Controllers.Api.FiveM.Players.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identity;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Server.PlayerConnection;

/// <summary>
/// Результат підготовки користувача до підключення.
/// </summary>
public sealed class PlayerConnectionResponse
{
	public required UserId UserId { get; init; }

	public required IReadOnlyList<CharacterResponse> Characters { get; init; }
}
