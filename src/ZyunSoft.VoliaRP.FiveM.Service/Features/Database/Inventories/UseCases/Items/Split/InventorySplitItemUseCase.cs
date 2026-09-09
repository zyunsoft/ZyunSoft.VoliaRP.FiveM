using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.AppendEntry;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Split;

/// <summary>
/// Розділяє стос на існуючий і новий предмет у тому самому інвентарі.
/// </summary>
public sealed class InventorySplitItemUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventorySaveOperationHistoryCommand inventorySaveOperationHistoryCommand,
	InventoryAppendOperationEntryHistoryCommand inventoryAppendOperationEntryHistoryCommand,
	InventoryUpdateCommand inventoryUpdateCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork)
{
	public Task<InventoryItem> ExecuteAsync(
		InventorySplitItemParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => SplitAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItem> SplitAsync(
		InventorySplitItemParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryItem remainingItem = parameters.Item.SplitQuantity(parameters.Quantity);

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Assignment,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
		await inventorySaveOperationHistoryCommand.ExecuteAsync(
			operation,
			InventoryOperationHistoryMode.Required,
			cancellationToken);

		InventoryItem splitItem = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				parameters.Item.Data.Definition,
				parameters.Quantity,
				operation),
			cancellationToken: cancellationToken);

		Inventory updatedInventory = inventoryUpdateCommand
			.Execute(parameters.Inventory, parameters.Item, remainingItem)
			.PlaceItem(splitItem);

		InventoryOperationEntry sourceEntry = operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.SplitSource,
			parameters.Quantity);
		InventoryOperationEntry resultEntry = operation.CreateEntry(
			splitItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.SplitResult,
			parameters.Quantity);

		await inventoryAppendOperationEntryHistoryCommand.ExecuteAsync(
			sourceEntry,
			InventoryOperationHistoryMode.Required,
			cancellationToken);
		await inventoryAppendOperationEntryHistoryCommand.ExecuteAsync(
			resultEntry,
			InventoryOperationHistoryMode.Required,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(remainingItem, cancellationToken);
		_ = await inventoryRepository.SaveAsync(updatedInventory, cancellationToken);

		return splitItem;
	}
}
