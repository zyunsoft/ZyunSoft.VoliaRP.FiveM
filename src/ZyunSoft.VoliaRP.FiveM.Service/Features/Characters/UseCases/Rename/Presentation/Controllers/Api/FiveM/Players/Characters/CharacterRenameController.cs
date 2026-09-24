using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Rename.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Перейменовує персонажа.
/// </summary>
public sealed class CharacterRenameController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterRenameUseCase characterRenameUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemOwnershipValidator)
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
