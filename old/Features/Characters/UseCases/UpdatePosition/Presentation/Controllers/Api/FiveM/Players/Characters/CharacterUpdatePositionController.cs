using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdatePosition.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Оновлює поточну позицію персонажа.
/// </summary>
public sealed class CharacterUpdatePositionController(
	UserRepository userRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterUpdatePositionUseCase characterUpdatePositionUseCase)
	: CharacterControllerBase(
		userRepository,
		inventoryItemOwnershipValidator)
{
	[HttpPatch("position")]
	public async Task<IActionResult> UpdateAsync(
		long playerId,
		long characterId,
		[FromBody] CharacterUpdatePositionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		ItemInstanceId resolvedCharacterId = await ResolveCharacterIdAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterUpdatePositionUseCase.ExecuteAsync(
			new CharacterUpdatePositionParameters(
				resolvedCharacterId,
				request.ToDomain()),
			cancellationToken);

		return NoContent();
	}
}
