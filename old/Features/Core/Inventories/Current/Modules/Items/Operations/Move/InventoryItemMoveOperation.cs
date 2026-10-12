using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Move;

/// <summary>
/// Перевіряє правила цільового інвентаря та переміщує предмет.
/// </summary>
public sealed class InventoryItemMoveOperation(
	IInventoryItemRepository inventoryItemRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>
	/// Переміщує предмет та записує його попереднє й нове розміщення в історію.
	/// </summary>
	public Task ExecuteAsync(
		InventoryItemId itemId,
		Inventory source,
		Inventory destination,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(source);
		ArgumentNullException.ThrowIfNull(destination);
		return ExecuteCoreAsync(itemId, source, destination, slot, context, false, cancellationToken);
	}

	/// <summary>
	/// Визначає єдиний слот, який приймає тип предмета, переміщує його та записує операцію в історію.
	/// </summary>
	public Task ExecuteToMatchingSlotAsync(
		InventoryItemId itemId,
		Inventory source,
		Inventory destination,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(source);
		ArgumentNullException.ThrowIfNull(destination);
		return ExecuteCoreAsync(itemId, source, destination, null, context, true, cancellationToken);
	}

	private Task ExecuteCoreAsync(
		InventoryItemId itemId,
		Inventory source,
		Inventory destination,
		InventorySlot? requestedSlot,
		InventoryOperationContext context,
		bool resolveSlotFromItemType,
		CancellationToken cancellationToken)
	{
		if (itemId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			if (!source.HasLoadedItems)
			{
				await inventoryItemRepository.LoadItemsAsync(source, transactionCancellationToken);
			}

			if (!ReferenceEquals(source, destination) && !destination.HasLoadedItems)
			{
				await inventoryItemRepository.LoadItemsAsync(destination, transactionCancellationToken);
			}

			InventoryItemPlacement placement = await inventoryItemRepository.FindPlacementAsync(
				itemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();

			if (placement.Inventory != source.Address)
			{
				throw new InventoryItemSourceMismatchException();
			}

			InventorySlot? destinationSlot = resolveSlotFromItemType
				? destination.GetSlotFor(placement.ItemType)
				: requestedSlot;
			context.EnsureValid();
			destination.EnsureCanPlace(placement.ItemType, destinationSlot);

			if (placement.Inventory == destination.Address && placement.Slot == destinationSlot)
			{
				return;
			}

			await inventoryItemRepository.MoveAsync(
				itemId,
				source,
				destination,
				destinationSlot,
				context,
				transactionCancellationToken);
			source.MoveItemTo(placement, destination, destinationSlot);
		}, cancellationToken);
	}
}
