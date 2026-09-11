using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Change.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Змінює базові дані персонажа.
/// </summary>
public sealed class CharacterChangeController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	CharacterChangeUseCase characterChangeUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemEnsureOwnershipCommand)
{
	[HttpPatch]
	public async Task<IActionResult> ChangeAsync(
		long playerId,
		long characterId,
		[FromBody] CharacterChangeRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		PlayerCharacterContext context = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterChangeUseCase.ExecuteAsync(
			new CharacterChangeParameters(context.Character, request.Gender),
			cancellationToken);

		return NoContent();
	}
}
