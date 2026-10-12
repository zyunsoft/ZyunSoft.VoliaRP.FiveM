using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players;

/// <summary>
/// Базовий контролер API-ресурсів конкретного гравця.
/// </summary>
[Route("players/{playerId:guid}")]
public abstract class PlayerControllerBase(
	IUserRepository userRepository) : FiveMControllerBase
{
	/// <summary>
	/// Отримує агрегат користувача за ідентифікатором маршруту.
	/// </summary>
	protected async Task<User> ResolvePlayerAsync(
		Guid playerId,
		CancellationToken cancellationToken = default)
	{
		if (!Guid.TryParse(
			User.FindFirst(ServiceApiAuthenticationDefaults.UserIdClaimType)?.Value,
			out Guid authenticatedUserId)
			|| authenticatedUserId != playerId)
		{
			throw new UserAccessDeniedException();
		}

		return await userRepository.FindByIdAsync(playerId, cancellationToken)
			?? throw new UserRequiredException();
	}
}
