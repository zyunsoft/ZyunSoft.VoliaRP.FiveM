using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Presentation;

/// <summary>
/// Базовий контролер API ресурсів авторизованого користувача.
/// </summary>
[Route("users/{userId:guid}")]
public abstract class UserControllerBase(IUserRepository userRepository) : FiveMControllerBase
{
	protected async Task<User> ResolveUserAsync(Guid userId, CancellationToken cancellationToken = default)
	{
		if (!TryGetAuthenticatedUserId(out Guid authenticatedUserId) || authenticatedUserId != userId)
		{
			throw new UserAccessDeniedException();
		}

		return await userRepository.FindByIdAsync(userId, cancellationToken)
			?? throw new UserRequiredException();
	}

	private bool TryGetAuthenticatedUserId(out Guid userId)
	{
		return Guid.TryParse(
			User.FindFirst(ServiceApiAuthenticationDefaults.UserIdClaimType)?.Value,
			out userId)
			&& userId != Guid.Empty;
	}
}
