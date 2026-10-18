using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender.Presentation;

/// <summary>HTTP-вхід до сценарію gender персонажа.</summary>
[Route("{characterId:guid}/creation")]
public sealed class CharacterGenderChangeController(IUserRepository userRepository, CharacterGenderChangeUseCase useCase)
	: CharacterControllerBase(userRepository)
{
	[HttpPut("gender")]
	public async Task<ActionResult<CharacterModel>> ExecuteAsync([FromRoute] Guid playerId, [FromRoute] Guid characterId,
		[FromBody] CharacterGenderSaveRequest request, CancellationToken cancellationToken)
	{
		User user = await ResolvePlayerAsync(playerId, cancellationToken);
		Character character = await useCase.ExecuteAsync(user, characterId,
			request.Gender, cancellationToken);
		return Ok(CharacterModel.FromDomain(character));
	}
}
