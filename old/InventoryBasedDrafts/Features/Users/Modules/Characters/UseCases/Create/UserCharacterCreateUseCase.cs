using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Create;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.UseCases.Create;

/// <summary>
/// Створює персонажа як предмет у конкретному слоті інвентаря користувача.
/// </summary>
public sealed class UserCharacterCreateUseCase(CharacterCreateUseCase createCharacter)
{
	/// <summary>
	/// Створює персонажа та додає його до інвентаря власника.
	/// </summary>
	public Task<Character> ExecuteAsync(
		UserCharacterCreateParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);
		ArgumentNullException.ThrowIfNull(parameters.UserId);

		InventoryAddress inventory = new(
			new(InventoryCodeValues.Owners.User),
			parameters.UserId.Value,
			new(InventoryCodeValues.UserCharacters.Inventory));
		InventoryOperationContext operationContext = new(
			InventoryCodeValues.Operations.Sources.CharacterCreation,
			parameters.UserId.Value,
			InventoryCodeValues.Operations.Actors.User,
			parameters.UserId.Value);

		return createCharacter.ExecuteAsync(
			new CharacterCreateParameters(
				parameters.Name,
				parameters.Gender,
				inventory,
				parameters.Slot,
				operationContext),
			cancellationToken);
	}
}
