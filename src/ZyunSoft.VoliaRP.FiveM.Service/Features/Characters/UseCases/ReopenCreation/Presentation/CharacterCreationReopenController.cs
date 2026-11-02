using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ReopenCreation.Presentation;

[Route("creation")]
public sealed class CharacterCreationReopenController(IUserRepository userRepository, CharacterCreationReopenUseCase useCase) : CharacterControllerBase(userRepository)
{
	[HttpPost("reopen")]
	public async Task<ActionResult<CharacterModel>> ExecuteAsync([FromRoute] Guid userId, [FromRoute] Guid characterId,
		[FromBody] CharacterCreationReopenRequest request, CancellationToken cancellationToken)
	{
		User user = await ResolveUserAsync(userId, cancellationToken);
		return Ok(CharacterModel.FromDomain(await useCase.ExecuteAsync(user, characterId, request.OperationId, cancellationToken)));
	}
}
