using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance.Presentation;

/// <summary>HTTP-вхід до сценарію appearance персонажа.</summary>
[Route("{characterId:guid}/creation")]
public sealed class CharacterAppearanceSaveController(IUserRepository userRepository, CharacterAppearanceSaveUseCase useCase)
	: CharacterControllerBase(userRepository)
{
	[HttpPut("appearance")]
	public async Task<ActionResult<CharacterModel>> ExecuteAsync([FromRoute] Guid playerId, [FromRoute] Guid characterId,
		[FromBody] CharacterAppearanceSaveRequest request, CancellationToken cancellationToken)
	{
		User user = await ResolvePlayerAsync(playerId, cancellationToken);
		Character character = await useCase.ExecuteAsync(user, characterId,
			request.Gender, request.Appearance.ToAppearances(), cancellationToken);
		return Ok(CharacterModel.FromDomain(character));
	}
}
