using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Змінює базові дані персонажа.
/// </summary>
public sealed class CharacterChangeGenderController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterChangeGenderUseCase characterChangeGenderUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemOwnershipValidator)
{
	[HttpPatch]
	public async Task<IActionResult> ChangeAsync(
		long playerId,
		long characterId,
		[FromBody] CharacterChangeGenderRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		PlayerCharacterContext context = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterChangeGenderUseCase.ExecuteAsync(
			new CharacterChangeGenderParameters(context.Character, request.Gender),
			cancellationToken);

		return NoContent();
	}
}
