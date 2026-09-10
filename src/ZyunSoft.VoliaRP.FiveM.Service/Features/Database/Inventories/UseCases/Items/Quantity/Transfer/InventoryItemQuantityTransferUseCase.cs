using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer;

/// <summary>
/// Переносить частину кількості між двома існуючими екземплярами одного предмета.
/// </summary>
public sealed class InventoryItemQuantityTransferUseCase(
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

		Inventory updatedSourceInventory = inventoryUpdateCommand.Execute(
			parameters.SourceInventory,
			sourceItem,
			transfer.Source);
		if (parameters.SourceInventory.Id == parameters.TargetInventory.Id)
		{
			Inventory updatedInventory = inventoryUpdateCommand.Execute(
				updatedSourceInventory,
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
				inventoryUpdateCommand.Execute(
					parameters.TargetInventory,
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
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
	}

	private static void AddOperationEntries(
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
}
