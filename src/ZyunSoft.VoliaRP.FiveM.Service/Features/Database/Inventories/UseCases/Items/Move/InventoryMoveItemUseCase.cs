using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Move;

/// <summary>
/// Переміщує предмет між слотами одного інвентаря або між різними інвентарями.
/// </summary>
public sealed class InventoryMoveItemUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemResolveCommand inventoryItemResolveCommand,
	InventorySaveOperationHistoryCommand inventorySaveOperationHistoryCommand,
	InventoryUpdateCommand inventoryUpdateCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork)
{
	public Task ExecuteAsync(
		InventoryMoveItemParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => MoveAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task MoveAsync(
		InventoryMoveItemParameters parameters,
		CancellationToken cancellationToken)
	{
		if (parameters.SourceInventory.Id == parameters.TargetInventory.Id)
		{
			await MoveWithinInventoryAsync(parameters, cancellationToken);
			return;
		}

		await MoveBetweenInventoriesAsync(parameters, cancellationToken);
	}

	private async Task MoveWithinInventoryAsync(
		InventoryMoveItemParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory inventory = parameters.SourceInventory;
		InventoryItem item = parameters.Item;
		InventoryContent? targetContent = inventory.GetContentAt(parameters.TargetSlotIndex);

		if (targetContent is null)
		{
			_ = await inventoryRepository.SaveAsync(
				inventory.MoveItem(item, parameters.TargetSlotIndex),
				cancellationToken);
			return;
		}

		if (targetContent.ItemInstanceId == item.Id)
		{
			return;
		}

		InventoryItem targetItem = await inventoryItemResolveCommand.ExecuteAsync(
			targetContent.ItemInstanceId,
			cancellationToken);

		InventoryItem mergedItem = item.MergeInto(targetItem);
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Transfer,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
		operation.AddEntry(operation.CreateEntry(
			item,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.StackMerged,
			item.Data.Quantity));
		operation.AddEntry(operation.CreateEntry(
			targetItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.StackReceived,
			item.Data.Quantity));

		await inventorySaveOperationHistoryCommand.ExecuteAsync(
			operation,
			parameters.HistoryMode,
			cancellationToken);

		_ = await inventoryItemRepository.SaveAsync(
			item.DecreaseQuantity(item.Data.Quantity),
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(mergedItem, cancellationToken);
		Inventory updatedInventory = inventoryUpdateCommand.Execute(
			inventory,
			item,
			item.DecreaseQuantity(item.Data.Quantity));
		updatedInventory = inventoryUpdateCommand.Execute(
			updatedInventory,
			targetItem,
			mergedItem);
		_ = await inventoryRepository.SaveAsync(
			updatedInventory,
			cancellationToken);
	}

	private async Task MoveBetweenInventoriesAsync(
		InventoryMoveItemParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory source = parameters.SourceInventory;
		Inventory target = parameters.TargetInventory;
		InventoryItem item = parameters.Item;
		InventoryContent? targetContent = target.GetContentAt(parameters.TargetSlotIndex);
		InventoryItem? targetItem = targetContent is null
			? null
			: await inventoryItemResolveCommand.ExecuteAsync(
				targetContent.ItemInstanceId,
				cancellationToken);
		InventoryItem? mergedItem = targetItem is null
			? null
			: item.MergeInto(targetItem);

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Transfer,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
		operation.AddEntry(operation.CreateEntry(
			item,
			InventoryOperationEntryDirection.Decrease,
			targetItem is null
				? InventoryOperationEntryReason.Transfer
				: InventoryOperationEntryReason.StackMerged,
			item.Data.Quantity));
		operation.AddEntry(operation.CreateEntry(
			targetItem ?? item,
			InventoryOperationEntryDirection.Increase,
			targetItem is null
				? InventoryOperationEntryReason.Transfer
				: InventoryOperationEntryReason.StackReceived,
			item.Data.Quantity));
		operation.AddTransfer(operation.CreateTransfer(
			item,
			source.Id,
			target.Id,
			InventoryItemTransferReason.Transfer,
			item.Data.Quantity));

		await inventorySaveOperationHistoryCommand.ExecuteAsync(
			operation,
			parameters.HistoryMode,
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventoryUpdateCommand.Execute(
				source,
				item,
				item.DecreaseQuantity(item.Data.Quantity)),
			cancellationToken);

		if (targetItem is null)
		{
			_ = await inventoryRepository.SaveAsync(
				target.PlaceItem(item, parameters.TargetSlotIndex),
				cancellationToken);
			return;
		}

		_ = await inventoryItemRepository.SaveAsync(
			item.DecreaseQuantity(item.Data.Quantity),
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(mergedItem!, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventoryUpdateCommand.Execute(target, targetItem, mergedItem!),
			cancellationToken);
	}
}
