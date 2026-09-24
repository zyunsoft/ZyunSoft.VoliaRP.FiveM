using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Character;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Отримує одного персонажа конкретного користувача.
/// </summary>
public sealed class CharacterController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterResolver characterResolver)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemOwnershipValidator)
{
	[HttpGet]
	public async Task<ActionResult<CharacterDetailsModel>> GetAsync(
		long playerId,
		long characterId,
		CancellationToken cancellationToken)
	{
		_ = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		CharacterDetails character = await characterResolver.ResolveAsync(
			new(characterId),
			cancellationToken);

		return Ok(CharacterDetailsModel.FromDomain(character));
	}
}
