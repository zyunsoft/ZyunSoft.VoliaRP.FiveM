using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.Players.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Застосовує налаштування зовнішності персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceSettingsController(
	UserRepository userRepository,
	CharacterRepository characterRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	CharacterApplyAppearanceSettingsUseCase characterApplyAppearanceSettingsUseCase)
	: CharacterControllerBase(
		userRepository,
		characterRepository,
		inventoryItemEnsureOwnershipCommand)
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
