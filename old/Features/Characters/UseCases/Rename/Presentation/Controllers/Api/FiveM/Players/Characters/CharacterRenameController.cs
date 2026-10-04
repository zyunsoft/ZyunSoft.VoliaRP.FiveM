using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Rename.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Перейменовує персонажа.
/// </summary>
public sealed class CharacterRenameController(
	UserRepository userRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterRenameUseCase characterRenameUseCase)
	: CharacterControllerBase(
		userRepository,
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

		ItemInstanceId resolvedCharacterId = await ResolveCharacterIdAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterRenameUseCase.ExecuteAsync(
			new CharacterRenameParameters(resolvedCharacterId, request.ToDomain()),
			cancellationToken);

		return NoContent();
	}
}
