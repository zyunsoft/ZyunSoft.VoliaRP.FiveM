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
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Swap;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip;

/// <summary>Екіпірує outfit персонажа та повертає попередній outfit до кишень.</summary>
public sealed class CharacterOutfitEquipOperation(
	InventoryItemMoveOperation inventoryItemMoveOperation,
	InventoryItemSwapOperation inventoryItemSwapOperation,
	IInventoryItemRepository inventoryItemRepository,
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Робить outfit активним для персонажа.</summary>
	public Task EquipAsync(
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
			if (outfit.Inventory == inventoryAddress && outfit.Slot == outfitSlot)
			{
				return;
			}

			if (outfit.Inventory != inventoryAddress || outfit.Slot is null || outfit.Slot == outfitSlot)
			{
				throw new InventoryItemSourceMismatchException();
			}

			await inventoryItemRepository.LoadItemsAsync(
				characterInventory,
				transactionCancellationToken);
			InventoryItemPlacement? activeOutfit = characterInventory.Items.SingleOrDefault(
				item => item.Slot == outfitSlot);
			if (activeOutfit is not null)
			{
				if (activeOutfit.ItemType != OutfitItemType.Value)
				{
					throw new CharacterOutfitItemTypeInvalidException();
				}

				await inventoryItemSwapOperation.ExecuteAsync(
					characterInventory,
					activeOutfit.ItemId,
					outfitItemId,
					context,
					cancellationToken: transactionCancellationToken);
			}
			else
			{
				await inventoryItemMoveOperation.ExecuteAsync(
					outfitItemId,
					characterInventory,
					characterInventory,
					outfitSlot,
					context,
					cancellationToken: transactionCancellationToken);
			}
		}, cancellationToken);
	}
}
