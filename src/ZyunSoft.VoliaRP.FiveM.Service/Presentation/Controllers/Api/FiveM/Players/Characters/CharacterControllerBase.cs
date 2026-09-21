using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Базовий контролер API-ресурсів персонажа конкретного гравця.
/// </summary>
[Route("characters/{characterId:long}")]
public abstract class CharacterControllerBase(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand)
	: PlayerControllerBase(userRepository)
{
	/// <summary>
	/// Отримує користувача та персонажа, перевіряючи належність персонажа користувачу.
	/// </summary>
	protected async Task<PlayerCharacterContext> ResolveCharacterAsync(
		long playerId,
		long characterId,
		CancellationToken cancellationToken = default)
	{
		User player = await ResolvePlayerAsync(playerId, cancellationToken);
		ItemInstanceId characterItemInstanceId = new(characterId);
		InventoryId playerInventoryId = new(
			UserInventoryCodes.OwnerType,
			player.Id.Value,
			UserInventoryCodes.PrimaryInventoryType);

		await inventoryItemEnsureOwnershipCommand.ExecuteAsync(
			characterItemInstanceId,
			playerInventoryId,
			cancellationToken);

		Character character = await characterRepository.GetAsync(
			characterItemInstanceId,
			cancellationToken);

		return new PlayerCharacterContext(player, character);
	}
}
