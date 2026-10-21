using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Presentation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;

/// <summary>
/// Базовий контролер API персонажів користувача.
/// </summary>
[Route("characters/{characterId:guid}")]
public abstract class CharacterControllerBase(IUserRepository userRepository)
	: UserControllerBase(userRepository)
{
	/// <summary>
	/// Отримує персонажа, що належить користувачу з поточного маршруту.
	/// </summary>
	protected async Task<Character> ResolveCharacterAsync(
		Guid userId,
		Guid characterId,
		CancellationToken cancellationToken = default)
	{
		User user = await ResolveUserAsync(userId, cancellationToken);
		return user.GetCharacters().SingleOrDefault(character => character.Id == characterId)
			?? throw new UserAccessDeniedException();
	}
}
