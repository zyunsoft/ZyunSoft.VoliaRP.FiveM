using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Move;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Unequip;

/// <summary>Знімає активний outfit і повертає його до кишень персонажа.</summary>
public sealed class CharacterOutfitUnequipOperation(
	InventoryItemMoveOperation inventoryItemMoveOperation,
	IInventoryItemRepository inventoryItemRepository,
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Повертає outfit з активного outfit до кишень персонажа.</summary>
	public Task UnequipAsync(
		Character character,
		InventoryItemId outfitItemId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			await characterRepository.LockForInventoryOperationAsync(
				character.UserId,
				character.Slot,
				transactionCancellationToken);

			InventoryItemPlacement outfit = await inventoryItemRepository.FindPlacementAsync(
				outfitItemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();
			if (outfit.ItemType != OutfitItemType.Value)
			{
				throw new CharacterOutfitItemTypeInvalidException();
			}

			CharacterInventory characterInventory = character.Inventory;
			InventoryAddress inventoryAddress = characterInventory.Address;
			InventorySlot outfitSlot = characterInventory.GetOutfitSlot();
			if (outfit.Inventory != inventoryAddress || outfit.Slot != outfitSlot)
			{
				throw new InventoryItemSourceMismatchException();
			}

			await inventoryItemRepository.LoadItemsAsync(
				characterInventory,
				transactionCancellationToken);
			InventorySlot destinationSlot = characterInventory.GetFreePocketSlot();

			await inventoryItemMoveOperation.ExecuteAsync(
				outfitItemId,
				characterInventory,
				characterInventory,
				destinationSlot,
				context,
				cancellationToken: transactionCancellationToken);
		}, cancellationToken);
	}
}
