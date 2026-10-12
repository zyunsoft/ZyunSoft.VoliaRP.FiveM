using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Swap;

/// <summary>
/// Перевіряє правила розміщення і атомарно міняє місцями два предмети в одному інвентарі.
/// </summary>
public sealed class InventoryItemSwapOperation(
	IInventoryItemRepository inventoryItemRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>
	/// Міняє місцями два предмети у різних слотах одного інвентаря й записує обидва переміщення в історію.
	/// </summary>
	public Task ExecuteAsync(
		Inventory inventory,
		InventoryItemId firstItemId,
		InventoryItemId secondItemId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		if (firstItemId.Value <= 0 || secondItemId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		if (firstItemId == secondItemId)
		{
			throw new InventoryItemsCannotBeSwappedException();
		}

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			context.EnsureValid();
			if (!inventory.HasLoadedItems)
			{
				await inventoryItemRepository.LoadItemsAsync(inventory, transactionCancellationToken);
			}
			InventoryItemId lowerId = firstItemId.Value < secondItemId.Value ? firstItemId : secondItemId;
			InventoryItemId higherId = firstItemId.Value < secondItemId.Value ? secondItemId : firstItemId;
			InventoryItemPlacement lower = await inventoryItemRepository.FindPlacementAsync(
				lowerId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();
			InventoryItemPlacement higher = await inventoryItemRepository.FindPlacementAsync(
				higherId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();

			if (lower.Inventory != higher.Inventory
				|| lower.Inventory != inventory.Address
				|| lower.Slot is not { } lowerSlot
				|| higher.Slot is not { } higherSlot
				|| lowerSlot == higherSlot)
			{
				throw new InventoryItemsCannotBeSwappedException();
			}

			inventory.EnsureCanPlace(lower.ItemType, higherSlot);
			inventory.EnsureCanPlace(higher.ItemType, lowerSlot);

			await inventoryItemRepository.SwapAsync(
				lower.ItemId,
				higher.ItemId,
				context,
				transactionCancellationToken);
			inventory.SwapItems(lower.ItemId, higher.ItemId);
		}, cancellationToken);
	}
}
