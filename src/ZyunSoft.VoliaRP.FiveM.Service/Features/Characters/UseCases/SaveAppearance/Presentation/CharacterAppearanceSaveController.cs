using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance.Presentation;

/// <summary>HTTP-вхід до сценарію appearance персонажа.</summary>
[Route("creation")]
public sealed class CharacterAppearanceSaveController(IUserRepository userRepository, CharacterAppearanceSaveUseCase useCase)
	: CharacterControllerBase(userRepository)
{
	[HttpPut("appearance")]
	public async Task<ActionResult<CharacterModel>> ExecuteAsync([FromRoute] Guid userId, [FromRoute] Guid characterId,
		[FromBody] CharacterAppearanceSaveRequest request, CancellationToken cancellationToken)
	{
		User user = await ResolveUserAsync(userId, cancellationToken);
		Character character = await useCase.ExecuteAsync(user, characterId,
			request.Gender, request.Appearance.ToAppearances(), cancellationToken);
		return Ok(CharacterModel.FromDomain(character));
	}
}
