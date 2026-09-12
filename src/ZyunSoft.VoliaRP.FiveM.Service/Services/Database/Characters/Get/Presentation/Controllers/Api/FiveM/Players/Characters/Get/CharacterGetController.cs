using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

using CharacterContract = ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation.CharacterModel;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation.Controllers.Api.FiveM.Players.Characters.Get;

/// <summary>
/// Отримує одного персонажа конкретного користувача.
/// </summary>
public sealed class CharacterGetController(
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
	public async Task<ActionResult<CharacterContract>> GetAsync(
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

		return Ok(CharacterContract.FromDomain(
			character.Character,
			character.AppearanceItems));
	}
}
