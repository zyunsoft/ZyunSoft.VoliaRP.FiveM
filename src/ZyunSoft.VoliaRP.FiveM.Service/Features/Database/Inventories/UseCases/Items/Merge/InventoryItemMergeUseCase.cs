using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Merge.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Merge;

/// <summary>
/// Об'єднує два сумісні предмети, вилучаючи джерельний екземпляр.
/// </summary>
public sealed class InventoryItemMergeUseCase(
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
	public Task<InventoryOperationResult<InventoryItemMergeResult>> ExecuteAsync(
		InventoryItemMergeParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => MergeAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItemMergeResult>> MergeAsync(
		InventoryItemMergeParameters parameters,
		CancellationToken cancellationToken)
	{
		if (parameters.SourceItem.Id == parameters.TargetItem.Id)
		{
			throw new InventoryItemMergeSameItemException();
		}

		await EnsureItemOwnershipAsync(
			parameters.SourceItem.Id,
			parameters.SourceInventory.Id,
			parameters.CheckSourceOwnership,
			cancellationToken);
		await EnsureItemOwnershipAsync(
			parameters.TargetItem.Id,
			parameters.TargetInventory.Id,
			parameters.CheckTargetOwnership,
			cancellationToken);

		InventoryItem mergedTarget = parameters.SourceItem.MergeInto(parameters.TargetItem);
		InventoryItem removedSource = parameters.SourceItem.Remove();
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Merge,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
		operation.AddEntry(operation.CreateEntry(
			parameters.SourceItem,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.StackMerged,
			parameters.SourceItem.Data.Quantity));
		operation.AddEntry(operation.CreateEntry(
			parameters.TargetItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.StackReceived,
			parameters.SourceItem.Data.Quantity));

		if (parameters.SourceInventory.Id != parameters.TargetInventory.Id)
		{
			operation.AddTransfer(operation.CreateTransfer(
				parameters.SourceItem,
				parameters.SourceInventory.Id,
				parameters.TargetInventory.Id,
				InventoryItemTransferReason.Transfer,
				parameters.SourceItem.Data.Quantity));
		}

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(removedSource, cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(mergedTarget, cancellationToken);

		Inventory updatedSourceInventory = inventoryUpdateCommand.Execute(
			parameters.SourceInventory,
			parameters.SourceItem,
			removedSource);
		if (parameters.SourceInventory.Id == parameters.TargetInventory.Id)
		{
			_ = await inventoryRepository.SaveAsync(
				inventoryUpdateCommand.Execute(
					updatedSourceInventory,
					parameters.TargetItem,
					mergedTarget),
				cancellationToken);
		}
		else
		{
			_ = await inventoryRepository.SaveAsync(updatedSourceInventory, cancellationToken);
			_ = await inventoryRepository.SaveAsync(
				inventoryUpdateCommand.Execute(
					parameters.TargetInventory,
					parameters.TargetItem,
					mergedTarget),
				cancellationToken);
		}

		return new InventoryOperationResult<InventoryItemMergeResult>(
			new InventoryItemMergeResult(removedSource, mergedTarget),
			operationId);
	}
}
