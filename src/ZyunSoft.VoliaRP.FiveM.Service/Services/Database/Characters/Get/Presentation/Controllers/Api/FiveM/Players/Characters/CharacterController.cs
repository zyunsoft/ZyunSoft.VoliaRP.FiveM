using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Отримує одного персонажа конкретного користувача.
/// </summary>
public sealed class CharacterController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	CharacterGetService characterGetService)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemEnsureOwnershipCommand)
{
	[HttpGet]
	public async Task<ActionResult<CharacterResponse>> GetAsync(
		long playerId,
		long characterId,
		CancellationToken cancellationToken)
	{
		_ = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		CharacterWithAppearanceItems character = await characterGetService.ExecuteAsync(
			new CharacterGetParameters(new(characterId)),
			cancellationToken);

		return Ok(CharacterResponse.FromDomain(character));
	}
}
