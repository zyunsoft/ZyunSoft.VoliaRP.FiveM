using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Перейменовує персонажа.
/// </summary>
public sealed class CharacterRenameController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	CharacterRenameUseCase characterRenameUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemEnsureOwnershipCommand)
{
	[HttpPatch("name")]
	public async Task<IActionResult> RenameAsync(
		long playerId,
		long characterId,
		[FromBody] CharacterRenameRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		PlayerCharacterContext context = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterRenameUseCase.ExecuteAsync(
			new CharacterRenameParameters(context.Character, request.ToDomain()),
			cancellationToken);

		return NoContent();
	}
}
