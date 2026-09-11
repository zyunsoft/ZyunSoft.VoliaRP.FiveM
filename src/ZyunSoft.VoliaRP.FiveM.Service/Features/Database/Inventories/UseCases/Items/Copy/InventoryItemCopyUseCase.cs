using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Copy;

/// <summary>
/// Створює копію предмета в цільовому інвентарі, не змінюючи джерельний предмет.
/// </summary>
public sealed class InventoryItemCopyUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryOwnedItemUseCase(
		inventoryOperationRepository,
		inventoryItemEnsureOwnershipCommand)
{
	public Task<InventoryOperationResult<InventoryItemCopyResult>> ExecuteAsync(
		InventoryItemCopyParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => CopyAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItemCopyResult>> CopyAsync(
		InventoryItemCopyParameters parameters,
		CancellationToken cancellationToken)
	{
		if (parameters.Item.IsRemoved)
		{
			throw new InventoryItemNotFoundException();
		}

		await EnsureItemOwnershipAsync(
			parameters.Item.Id,
			parameters.SourceInventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Copy,
			parameters.OperationContext);
		OperationId operationId = await SaveOperationHistoryAsync(
			operation,
			cancellationToken);

		InventoryItem copiedItem = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				parameters.Item.Data.Definition,
				parameters.Item.Data.Quantity,
				operation),
			cancellationToken: cancellationToken);

		Inventory updatedTargetInventory = parameters.TargetSlotIndex is { } targetSlotIndex
			? parameters.TargetInventory.PlaceItem(copiedItem, targetSlotIndex)
			: parameters.TargetInventory.PlaceItem(copiedItem);

		InventoryOperationEntry sourceEntry = operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Unchanged,
			InventoryOperationEntryReason.CopySource,
			parameters.Item.Data.Quantity);
		InventoryOperationEntry copiedEntry = operation.CreateEntry(
			copiedItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.CopyResult,
			copiedItem.Data.Quantity);

		await AppendOperationEntriesHistoryAsync(
			[sourceEntry, copiedEntry],
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			updatedTargetInventory,
			cancellationToken);

		return new InventoryOperationResult<InventoryItemCopyResult>(
			new InventoryItemCopyResult(
				copiedItem,
				InventoryItemCopyMode.Created,
				parameters.Item.Id,
				parameters.SourceInventory.Id,
				parameters.TargetInventory.Id),
			operationId);
	}
}
