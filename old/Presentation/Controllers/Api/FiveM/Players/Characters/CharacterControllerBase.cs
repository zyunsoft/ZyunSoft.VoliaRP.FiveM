using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Базовий контролер API-ресурсів персонажа конкретного гравця.
/// </summary>
[Route("characters/{characterId:long}")]
public abstract class CharacterControllerBase(
	UserRepository userRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator)
	: PlayerControllerBase(userRepository)
{
	/// <summary>
	/// Отримує посилання на персонажа та перевіряє його належність користувачу.
	/// </summary>
	protected async Task<ItemInstanceId> ResolveCharacterIdAsync(
		long playerId,
		long characterId,
		CancellationToken cancellationToken = default)
	{
		User player = await ResolvePlayerAsync(playerId, cancellationToken);
		ItemInstanceId characterItemInstanceId = new(characterId);
		InventoryId playerInventoryId = UserPrimaryInventory.IdFor(player.Id);

		await inventoryItemOwnershipValidator.EnsureAsync(
			characterItemInstanceId,
			playerInventoryId,
			cancellationToken);

		return characterItemInstanceId;
	}
}
