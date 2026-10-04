using System.Globalization;

using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players;

/// <summary>
/// Базовий контролер API-ресурсів конкретного гравця.
/// </summary>
[Route("players/{playerId:long}")]
public abstract class PlayerControllerBase(
	IUserRepository userRepository) : FiveMControllerBase
{
	/// <summary>
	/// Отримує агрегат користувача за ідентифікатором маршруту.
	/// </summary>
	protected async Task<User> ResolvePlayerAsync(
		long playerId,
		CancellationToken cancellationToken = default)
	{
		if (!long.TryParse(
			User.FindFirst(ServiceApiAuthenticationDefaults.UserIdClaimType)?.Value,
			NumberStyles.None,
			CultureInfo.InvariantCulture,
			out var authenticatedUserId)
			|| authenticatedUserId != playerId)
		{
			throw new UserAccessDeniedException();
		}

		UserId id = new(playerId);
		return await userRepository.FindByIdAsync(id, cancellationToken)
			?? throw new UserRequiredException();
	}
}
