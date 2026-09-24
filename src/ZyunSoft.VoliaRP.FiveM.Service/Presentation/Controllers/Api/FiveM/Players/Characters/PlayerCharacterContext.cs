using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Агрегати користувача та персонажа, отримані з вкладеного маршруту.
/// </summary>
public sealed record PlayerCharacterContext(
	User Player,
	Character Character);
