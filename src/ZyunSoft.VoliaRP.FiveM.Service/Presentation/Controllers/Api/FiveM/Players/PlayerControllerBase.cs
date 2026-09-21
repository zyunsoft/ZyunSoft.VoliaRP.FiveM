using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identity;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players;

/// <summary>
/// Базовий контролер API-ресурсів конкретного гравця.
/// </summary>
[Route("players/{playerId:long}")]
public abstract class PlayerControllerBase(
	UserRepository userRepository) : FiveMControllerBase
{
	/// <summary>
	/// Отримує агрегат користувача за ідентифікатором маршруту.
	/// </summary>
	protected async Task<User> ResolvePlayerAsync(
		long playerId,
		CancellationToken cancellationToken = default)
	{
		UserId id = new(playerId);
		return await userRepository.FindByIdAsync(id, cancellationToken)
			?? throw new UserRequiredException();
	}
}
