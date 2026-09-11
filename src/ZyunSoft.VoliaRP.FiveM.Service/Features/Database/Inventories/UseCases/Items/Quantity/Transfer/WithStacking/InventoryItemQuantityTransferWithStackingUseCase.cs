using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.WithStacking;

/// <summary>
/// Переносить частину кількості в інший інвентарь із пріоритетним об'єднанням у стос.
/// </summary>
public sealed class InventoryItemQuantityTransferWithStackingUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	InventoryUpdateCommand inventoryUpdateCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryOwnedItemUseCase(
		inventoryOperationRepository,
		inventoryItemEnsureOwnershipCommand)
{
	public Task<InventoryOperationResult<InventoryItemQuantityTransfer>> ExecuteAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => TransferAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItemQuantityTransfer>> TransferAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		CancellationToken cancellationToken)
	{
		parameters.SourceItem.EnsureCanTransferQuantity(parameters.Quantity);

		await EnsureItemOwnershipAsync(
			parameters.SourceItem.Id,
			parameters.SourceInventory.Id,
			parameters.CheckSourceOwnership,
			cancellationToken);

		InventoryItem? targetItem = await FindStackTargetAsync(
			parameters,
			cancellationToken);
		if (targetItem is not null)
		{
			return await TransferToExistingItemAsync(
				parameters,
				targetItem,
				cancellationToken);
		}

		return parameters.Quantity == parameters.SourceItem.Data.Quantity
			? await TransferWholeItemAsync(parameters, cancellationToken)
			: await TransferToNewItemAsync(parameters, cancellationToken);
	}

	private async Task<InventoryItem?> FindStackTargetAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		CancellationToken cancellationToken)
	{
		IReadOnlyList<InventoryItem> candidates = await inventoryItemRepository.FindByTypeAsync(
			parameters.TargetInventory.Id,
			parameters.SourceItem.Data.Definition.Type,
			includeRemoved: false,
			definitionCodes: [parameters.SourceItem.Data.Definition.Code],
			cancellationToken: cancellationToken);

		foreach (InventoryItem candidate in candidates)
		{
			if (candidate.Id == parameters.SourceItem.Id ||
				!candidate.CanStackWith(parameters.SourceItem) ||
				!candidate.CanAddQuantity(parameters.Quantity))
			{
				continue;
			}

			InventoryItem lockedCandidate = await inventoryItemRepository.GetForUpdateAsync(
				candidate.Id,
				cancellationToken);
			if (lockedCandidate.Id != parameters.SourceItem.Id &&
				lockedCandidate.CanStackWith(parameters.SourceItem) &&
				lockedCandidate.CanAddQuantity(parameters.Quantity))
			{
				return lockedCandidate;
			}
		}

		return null;
	}

	private async Task<InventoryOperationResult<InventoryItemQuantityTransfer>> TransferToExistingItemAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		InventoryItem targetItem,
		CancellationToken cancellationToken)
	{
		InventoryItemQuantityTransfer transfer = parameters.SourceItem.TransferQuantityTo(
			targetItem,
			parameters.Quantity);
		InventoryOperation operation = CreateOperation(parameters);
		AddTransferEntries(operation, parameters.SourceItem, targetItem, parameters.Quantity);
		AddInventoryTransfer(operation, parameters, parameters.SourceItem);

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(transfer.Source, cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(transfer.Target, cancellationToken);
		await SaveUpdatedInventoriesAsync(
			parameters,
			parameters.SourceItem,
			transfer.Source,
			targetItem,
			transfer.Target,
			cancellationToken);

		return new InventoryOperationResult<InventoryItemQuantityTransfer>(transfer, operationId);
	}

	private async Task<InventoryOperationResult<InventoryItemQuantityTransfer>> TransferWholeItemAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryOperation operation = CreateOperation(parameters);
		AddTransferEntries(
			operation,
			parameters.SourceItem,
			parameters.SourceItem,
			parameters.Quantity);
		AddInventoryTransfer(operation, parameters, parameters.SourceItem);

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		InventoryItem removedSource = parameters.SourceItem.Remove();
		Inventory updatedSourceInventory = parameters.SourceInventory.RemoveItem(parameters.SourceItem);
		Inventory updatedTargetInventory = parameters.TargetSlotIndex is { } targetSlotIndex
			? parameters.TargetInventory.PlaceItem(parameters.SourceItem, targetSlotIndex)
			: parameters.TargetInventory.PlaceItem(parameters.SourceItem);

		await SaveInventoriesAsync(
			parameters,
			updatedSourceInventory,
			updatedTargetInventory,
			cancellationToken);

		return new InventoryOperationResult<InventoryItemQuantityTransfer>(
			new InventoryItemQuantityTransfer(removedSource, parameters.SourceItem),
			operationId);
	}

	private async Task<InventoryOperationResult<InventoryItemQuantityTransfer>> TransferToNewItemAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryItem remainingSource = parameters.SourceItem.SplitQuantity(parameters.Quantity);
		InventoryOperation operation = CreateOperation(parameters);
		InventoryOperationEntry sourceEntry = operation.CreateEntry(
			parameters.SourceItem,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.TransferSource,
			parameters.Quantity);
		operation.AddEntry(sourceEntry);

		OperationId operationId = await SaveOperationHistoryAsync(
			operation,
			cancellationToken);
		InventoryItem newTarget = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				parameters.SourceItem.Data.Definition,
				parameters.Quantity,
				operation),
			cancellationToken: cancellationToken);

		Inventory updatedSourceInventory = inventoryUpdateCommand.Execute(
			parameters.SourceInventory,
			parameters.SourceItem,
			remainingSource);
		Inventory updatedTargetInventory;
		if (parameters.SourceInventory.Id == parameters.TargetInventory.Id)
		{
			updatedTargetInventory = parameters.TargetSlotIndex is { } targetSlotIndex
				? updatedSourceInventory.PlaceItem(newTarget, targetSlotIndex)
				: updatedSourceInventory.PlaceItem(newTarget);
		}
		else
		{
			updatedTargetInventory = parameters.TargetSlotIndex is { } targetSlotIndex
				? parameters.TargetInventory.PlaceItem(newTarget, targetSlotIndex)
				: parameters.TargetInventory.PlaceItem(newTarget);
		}

		InventoryOperationEntry targetEntry = operation.CreateEntry(
			newTarget,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.TransferTarget,
			parameters.Quantity);
		InventoryItemTransfer transfer = operation.CreateTransfer(
			newTarget,
			parameters.SourceInventory.Id,
			parameters.TargetInventory.Id,
			InventoryItemTransferReason.Transfer,
			parameters.Quantity);
		await AppendOperationEntriesHistoryAsync(
			[targetEntry],
			cancellationToken);
		if (parameters.SourceInventory.Id != parameters.TargetInventory.Id)
		{
			await AppendOperationTransferHistoryAsync(transfer, cancellationToken);
		}

		_ = await inventoryItemRepository.SaveAsync(remainingSource, cancellationToken);
		await SaveInventoriesAsync(
			parameters,
			updatedSourceInventory,
			updatedTargetInventory,
			cancellationToken);

		return new InventoryOperationResult<InventoryItemQuantityTransfer>(
			new InventoryItemQuantityTransfer(remainingSource, newTarget),
			operationId);
	}

	private async Task SaveUpdatedInventoriesAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		InventoryItem sourceItem,
		InventoryItem updatedSourceItem,
		InventoryItem targetItem,
		InventoryItem updatedTargetItem,
		CancellationToken cancellationToken)
	{
		Inventory updatedSourceInventory = inventoryUpdateCommand.Execute(
			parameters.SourceInventory,
			sourceItem,
			updatedSourceItem);
		Inventory updatedTargetInventory = inventoryUpdateCommand.Execute(
			parameters.TargetInventory.Id == parameters.SourceInventory.Id
				? updatedSourceInventory
				: parameters.TargetInventory,
			targetItem,
			updatedTargetItem);
		await SaveInventoriesAsync(
			parameters,
			updatedSourceInventory,
			updatedTargetInventory,
			cancellationToken);
	}

	private async Task SaveInventoriesAsync(
		InventoryItemQuantityTransferWithStackingParameters parameters,
		Inventory sourceInventory,
		Inventory targetInventory,
		CancellationToken cancellationToken)
	{
		if (parameters.SourceInventory.Id == parameters.TargetInventory.Id)
		{
			_ = await inventoryRepository.SaveAsync(targetInventory, cancellationToken);
			return;
		}

		_ = await inventoryRepository.SaveAsync(sourceInventory, cancellationToken);
		_ = await inventoryRepository.SaveAsync(targetInventory, cancellationToken);
	}

	private static InventoryOperation CreateOperation(
		InventoryItemQuantityTransferWithStackingParameters parameters)
	{
		return InventoryOperation.Create(
			InventoryOperationType.Transfer,
			parameters.OperationContext);
	}

	private static void AddTransferEntries(
		InventoryOperation operation,
		InventoryItem sourceItem,
		InventoryItem targetItem,
		int quantity)
	{
		operation.AddEntry(operation.CreateEntry(
			sourceItem,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.TransferSource,
			quantity));
		operation.AddEntry(operation.CreateEntry(
			targetItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.TransferTarget,
			quantity));
	}

	private static void AddInventoryTransfer(
		InventoryOperation operation,
		InventoryItemQuantityTransferWithStackingParameters parameters,
		InventoryItem item)
	{
		if (parameters.SourceInventory.Id != parameters.TargetInventory.Id)
		{
			operation.AddTransfer(operation.CreateTransfer(
				item,
				parameters.SourceInventory.Id,
				parameters.TargetInventory.Id,
				InventoryItemTransferReason.Transfer,
				parameters.Quantity));
		}
	}
}
