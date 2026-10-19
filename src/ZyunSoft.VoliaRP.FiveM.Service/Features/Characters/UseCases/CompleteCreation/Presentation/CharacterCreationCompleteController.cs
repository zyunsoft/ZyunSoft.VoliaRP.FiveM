using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Presentation;

/// <summary>Приймає явне завершення створення персонажа.</summary>
[Route("{characterId:guid}/creation")]
public sealed class CharacterCreationCompleteController(IUserRepository userRepository, CharacterCreationCompleteUseCase useCase,
	InventoryItemModelFactory inventoryItemModelFactory, TimeProvider timeProvider)
	: CharacterControllerBase(userRepository)
{
	[HttpPost("complete")]
	public async Task<ActionResult<CharacterModel>> ExecuteAsync([FromRoute] Guid playerId, [FromRoute] Guid characterId,
		[FromBody] CharacterCreationCompleteRequest request, CancellationToken cancellationToken)
	{
		User user = await ResolvePlayerAsync(playerId, cancellationToken);
		Character character = await useCase.ExecuteAsync(user, characterId,
			request.Gender, request.Appearance.ToAppearances(), new CharacterName(request.FirstName, request.LastName),
			request.DateOfBirth, request.StarterOutfitCode, cancellationToken);
		return Ok(CharacterWithInventoryModel.CreateFromDomain(character, timeProvider.GetUtcNow(), inventoryItemModelFactory));
	}
}
