using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Quantity.Transfer.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Quantity.Transfer;

/// <summary>
/// Переносить частину кількості між двома існуючими екземплярами одного предмета.
/// </summary>
public sealed class InventoryItemQuantityTransferUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemUseCase(inventoryOperationRepository)
{
	public Task<InventoryOperationResult<InventoryItemQuantityTransfer>> ExecuteAsync(
		InventoryItemQuantityTransferParameters parameters,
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
		InventoryItemQuantityTransferParameters parameters,
		CancellationToken cancellationToken)
	{
		await inventoryItemOwnershipValidator.EnsureIfRequiredAsync(
			parameters.SourceItem.Id,
			parameters.SourceInventory.Id,
			parameters.CheckSourceOwnership,
			cancellationToken);
		await inventoryItemOwnershipValidator.EnsureIfRequiredAsync(
			parameters.TargetItem.Id,
			parameters.TargetInventory.Id,
			parameters.CheckTargetOwnership,
			cancellationToken);

		if (parameters.SourceItem.Id == parameters.TargetItem.Id)
		{
			throw new InventoryItemQuantityTransferSameItemException();
		}

		InventoryItem sourceItem = parameters.SourceItem;
		InventoryItem targetItem = parameters.TargetItem;

		InventoryItemQuantityTransfer transfer = sourceItem.TransferQuantityTo(
			targetItem,
			parameters.Quantity);
		InventoryOperation operation = CreateOperation(parameters);
		AddOperationEntries(operation, sourceItem, targetItem, parameters.Quantity);
		if (parameters.SourceInventory.Id != parameters.TargetInventory.Id)
		{
			operation.AddTransfer(operation.CreateTransfer(
				sourceItem,
				parameters.SourceInventory.Id,
				parameters.TargetInventory.Id,
				InventoryItemTransferReason.Transfer,
				parameters.Quantity));
		}

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(transfer.Source, cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(transfer.Target, cancellationToken);

		Inventory updatedSourceInventory = parameters.SourceInventory.UpdateItem(
			sourceItem,
			transfer.Source);
		if (parameters.SourceInventory.Id == parameters.TargetInventory.Id)
		{
			Inventory updatedInventory = updatedSourceInventory.UpdateItem(
				targetItem,
				transfer.Target);
			_ = await inventoryRepository.SaveAsync(
				updatedInventory,
				cancellationToken);
		}
		else
		{
			_ = await inventoryRepository.SaveAsync(
				updatedSourceInventory,
				cancellationToken);
			_ = await inventoryRepository.SaveAsync(
				parameters.TargetInventory.UpdateItem(
					targetItem,
					transfer.Target),
				cancellationToken);
		}

		return new InventoryOperationResult<InventoryItemQuantityTransfer>(transfer, operationId);
	}

	private static InventoryOperation CreateOperation(
		InventoryItemQuantityTransferParameters parameters)
	{
		return InventoryOperation.Create(
			InventoryOperationType.Transfer,
			parameters.OperationContext);
	}

	private static void AddOperationEntries(
		InventoryOperation operation,
		InventoryItem sourceItem,
		InventoryItem targetItem,
		long quantity)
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
}
