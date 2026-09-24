using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ApplyAppearanceSettings.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Застосовує налаштування зовнішності персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceSettingsController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	CharacterApplyAppearanceSettingsUseCase characterApplyAppearanceSettingsUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemOwnershipValidator)
{
	[HttpPut("appearance/settings")]
	public async Task<IActionResult> ApplyAsync(
		long playerId,
		long characterId,
		[FromBody] CharacterApplyAppearanceSettingsRequest request,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(request);

		PlayerCharacterContext context = await ResolveCharacterAsync(
			playerId,
			characterId,
			cancellationToken);

		_ = await characterApplyAppearanceSettingsUseCase.ExecuteAsync(
			new CharacterApplyAppearanceSettingsParameters(
				context.Character,
				request.ToDomain()),
			cancellationToken);

		return NoContent();
	}
}
