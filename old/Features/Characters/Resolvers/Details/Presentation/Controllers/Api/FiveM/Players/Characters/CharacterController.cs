using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

using CharacterDetailsAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.CharacterDetails;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Details.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Отримує одного персонажа конкретного користувача.
/// </summary>
public sealed class CharacterController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterDetailsResolver characterDetailsResolver)
	: CharacterControllerBase(
		userRepository,
		inventoryItemOwnershipValidator)
{
	[HttpGet]
	public async Task<ActionResult<CharacterDetailsModel>> GetAsync(
		long playerId,
		long characterId,
		CancellationToken cancellationToken)
	{
		ItemInstanceId resolvedCharacterId = await ResolveCharacterIdAsync(
			playerId,
			characterId,
			cancellationToken);

		Character characterData = await characterRepository.GetAsync(
			resolvedCharacterId,
			cancellationToken);
		CharacterDetailsAggregate character = await characterDetailsResolver.ResolveAsync(
			characterData,
			cancellationToken);

		return Ok(CharacterDetailsModel.FromDomain(character));
	}
}
