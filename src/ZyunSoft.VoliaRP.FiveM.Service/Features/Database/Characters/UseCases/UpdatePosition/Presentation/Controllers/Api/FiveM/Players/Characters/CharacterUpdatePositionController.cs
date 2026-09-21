using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.UpdatePosition.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Оновлює поточну позицію персонажа.
/// </summary>
public sealed class CharacterUpdatePositionController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	CharacterUpdatePositionUseCase characterUpdatePositionUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemEnsureOwnershipCommand)
{
	[HttpPatch("position")]
	public async Task<IActionResult> UpdateAsync(
		long playerId,
		long characterId,
		[FromBody] CharacterUpdatePositionRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		PlayerCharacterContext context = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterUpdatePositionUseCase.ExecuteAsync(
			new CharacterUpdatePositionParameters(
				context.Character,
				request.ToDomain()),
			cancellationToken);

		return NoContent();
	}
}
