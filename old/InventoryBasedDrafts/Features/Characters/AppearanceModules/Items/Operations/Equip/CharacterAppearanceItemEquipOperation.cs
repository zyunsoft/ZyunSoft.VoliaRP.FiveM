using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.Equip;

/// <summary>
/// Екіпірує предмет зовнішності, повертаючи попередній предмет того ж типу у сховище.
/// </summary>
public sealed class CharacterAppearanceItemEquipOperation
{
	private readonly CharacterAppearanceItemEquipmentPolicy equipmentPolicy;
	private readonly IInventoryItemRepository inventoryItemRepository;
	private readonly InventoryItemMoveOperation inventoryItemMoveOperation;
	private readonly IUnitOfWork unitOfWork;

	internal CharacterAppearanceItemEquipOperation(
		CharacterAppearanceItemEquipmentPolicy equipmentPolicy,
		IInventoryItemRepository inventoryItemRepository,
		InventoryItemMoveOperation inventoryItemMoveOperation,
		IUnitOfWork unitOfWork)
	{
		ArgumentNullException.ThrowIfNull(equipmentPolicy);
		ArgumentNullException.ThrowIfNull(inventoryItemRepository);
		ArgumentNullException.ThrowIfNull(inventoryItemMoveOperation);
		ArgumentNullException.ThrowIfNull(unitOfWork);
		this.equipmentPolicy = equipmentPolicy;
		this.inventoryItemRepository = inventoryItemRepository;
		this.inventoryItemMoveOperation = inventoryItemMoveOperation;
		this.unitOfWork = unitOfWork;
	}

	/// <summary>
	/// Переміщує предмет зі сховища персонажа у відповідне місце екіпірування.
	/// </summary>
	public Task ExecuteAsync(
		InventoryItemId characterId,
		InventoryItemId itemId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		if (characterId.Value <= 0 || itemId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryItemPlacement placement = await inventoryItemRepository.FindPlacementAsync(
				itemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();
			(InventoryAddress destination, InventorySlot? slot) = equipmentPolicy.GetEquipmentAddress(
				characterId,
				placement.ItemType);
			if (placement.Inventory == destination && placement.Slot == slot)
			{
				return;
			}

			equipmentPolicy.EnsureInStorage(placement, characterId);
			if (slot is { } targetSlot)
			{
				IReadOnlyList<InventoryItemPlacement> equippedItems = await inventoryItemRepository.FindByInventoryAsync(
					destination,
					transactionCancellationToken);
				InventoryItemPlacement? existingItem = equippedItems.FirstOrDefault(
					item => item.Slot == targetSlot && item.ItemId != itemId);
				if (existingItem is not null)
				{
					await inventoryItemMoveOperation.ExecuteAsync(
						existingItem.ItemId,
						equipmentPolicy.GetStorageAddress(characterId),
						null,
						context,
						transactionCancellationToken);
				}
			}

			await inventoryItemMoveOperation.ExecuteAsync(
				itemId,
				destination,
				slot,
				context,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
