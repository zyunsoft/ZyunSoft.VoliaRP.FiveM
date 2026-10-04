using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create;

/// <summary>
/// Створює персонажа у вільній позиції користувача.
/// </summary>
public sealed class CharacterCreateOperation(
	ICharacterRepository characterRepository,
	OutfitCreateOperation characterOutfitCreateOperation,
	CharacterOutfitEquipOperation characterOutfitEquipOperation,
	IUnitOfWork unitOfWork,
	TimeProvider timeProvider)
{
	/// <summary>
	/// Створює персонажа та зберігає його під складеним ключем «користувач + слот».
	/// </summary>
	public Task<Character> ExecuteAsync(
		CharacterCreateParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character? existingCharacter = await characterRepository.FindAsync(
				parameters.UserId,
				parameters.Slot,
				transactionCancellationToken);
			if (existingCharacter is not null)
			{
				throw new CharacterSlotOccupiedException();
			}

			Character character = Character.Create(
				parameters.UserId,
				parameters.Slot,
				CharacterName.DefaultFor(parameters.Gender),
				parameters.Gender,
				timeProvider.GetUtcNow());
			await characterRepository.CreateAsync(character, transactionCancellationToken);
			InventoryEntityKey characterKey = InventoryEntityKey.FromComposite(
				character.UserId.Value,
				character.Slot.Value);
			InventoryOperationContext context = new(
				InventoryOperationSourceTypeCodes.CharacterCreation,
				characterKey,
				InventoryOperationActorTypeCodes.User,
				InventoryEntityKey.FromId(character.UserId.Value));
			Outfit initialOutfit = await characterOutfitCreateOperation.ExecuteAsync(
				character.Inventory,
				character.Inventory.GetFreePocketSlot(),
				OutfitName.Default,
				InventoryWeight.Zero,
				context,
				transactionCancellationToken);
			await characterOutfitEquipOperation.EquipAsync(
				character,
				initialOutfit.Id,
				context,
				transactionCancellationToken);
			return character;
		}, cancellationToken);
	}
}
