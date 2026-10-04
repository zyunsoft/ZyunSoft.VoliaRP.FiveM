using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Move;

/// <summary>
/// Переміщує предмет у вільний слот одного або іншого інвентаря.
/// </summary>
public sealed class InventoryItemMoveOperation(
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	InventoryItemRepository inventoryItemRepository,
	IEnumerable<IInventoryItemTransferRule> transferRules,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemOperation(inventoryOperationRepository)
{
	public Task<InventoryOperationResult> ExecuteAsync(
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => MoveAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult> MoveAsync(
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory sourceInventory;
		Inventory targetInventory;
		if (parameters.SourceInventoryId == parameters.TargetInventoryId)
		{
			sourceInventory = await inventoryRepository.GetForUpdateAsync(
				parameters.SourceInventoryId, cancellationToken);
			targetInventory = sourceInventory;
		}
		else if (parameters.SourceInventoryId < parameters.TargetInventoryId)
		{
			sourceInventory = await inventoryRepository.GetForUpdateAsync(
				parameters.SourceInventoryId, cancellationToken);
			targetInventory = await inventoryRepository.GetForUpdateAsync(
				parameters.TargetInventoryId, cancellationToken);
		}
		else
		{
			targetInventory = await inventoryRepository.GetForUpdateAsync(
				parameters.TargetInventoryId, cancellationToken);
			sourceInventory = await inventoryRepository.GetForUpdateAsync(
				parameters.SourceInventoryId, cancellationToken);
		}

		InventoryItem item = await inventoryItemRepository.GetForUpdateAsync(
			parameters.ItemId, cancellationToken);
		if (item.IsRemoved)
		{
			throw new InventoryItemNotFoundException();
		}

		await inventoryItemOwnershipValidator.EnsureAsync(
			item.Id,
			sourceInventory.Id,
			cancellationToken);

		foreach (IInventoryItemTransferRule rule in transferRules)
		{
			await rule.EnsureAllowedAsync(
				item,
				sourceInventory,
				targetInventory,
				parameters.OperationContext,
				cancellationToken);
		}

		return sourceInventory.Id == targetInventory.Id
			? await MoveWithinInventoryAsync(item, sourceInventory, parameters, cancellationToken)
			: await MoveBetweenInventoriesAsync(item, sourceInventory, targetInventory, parameters, cancellationToken);
	}

	private async Task<InventoryOperationResult> MoveWithinInventoryAsync(
		InventoryItem item,
		Inventory inventory,
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryContent? targetContent = inventory.GetContentAt(
			parameters.TargetSlotIndex);
		if (targetContent is not null)
		{
			if (targetContent.ItemInstanceId == item.Id)
			{
				return new InventoryOperationResult(null);
			}

			throw new InventorySlotOccupiedException();
		}

		Inventory movedInventory = inventory.MoveItem(item, parameters.TargetSlotIndex);
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Update,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			item,
			inventory.Id,
			InventoryOperationEntryDirection.Unchanged,
			InventoryOperationEntryReason.Update));
		OperationId operationId = await SaveOperationHistoryAsync(operation, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			movedInventory,
			cancellationToken);

		return new InventoryOperationResult(operationId);
	}

	private async Task<InventoryOperationResult> MoveBetweenInventoriesAsync(
		InventoryItem item,
		Inventory sourceInventory,
		Inventory targetInventory,
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken)
	{
		if (targetInventory.GetContentAt(parameters.TargetSlotIndex) is not null)
		{
			throw new InventorySlotOccupiedException();
		}

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Transfer,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			item,
			sourceInventory.Id,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.Transfer,
			item.Data.Quantity));
		operation.AddEntry(operation.CreateEntry(
			item,
			targetInventory.Id,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Transfer,
			item.Data.Quantity));
		operation.AddTransfer(operation.CreateTransfer(
			item,
			sourceInventory.Id,
			targetInventory.Id,
			InventoryItemTransferReason.Transfer,
			item.Data.Quantity));

		Inventory updatedSource = sourceInventory.RemoveItem(item);
		Inventory updatedTarget = targetInventory.PlaceItem(item, parameters.TargetSlotIndex);
		OperationId operationId = await SaveOperationHistoryAsync(operation, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			updatedSource,
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			updatedTarget,
			cancellationToken);

		return new InventoryOperationResult(operationId);
	}
}
