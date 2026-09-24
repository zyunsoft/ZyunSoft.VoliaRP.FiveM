using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Split;

/// <summary>
/// Розділяє стос на існуючий і новий предмет у тому самому інвентарі.
/// </summary>
public sealed class InventoryItemSplitUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemUseCase(inventoryOperationRepository)
{
	public Task<InventoryOperationResult<InventoryItem>> ExecuteAsync(
		InventoryItemSplitParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => SplitAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItem>> SplitAsync(
		InventoryItemSplitParameters parameters,
		CancellationToken cancellationToken)
	{
		await inventoryItemOwnershipValidator.EnsureIfRequiredAsync(
			parameters.Item.Id,
			parameters.Inventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		InventoryItem remainingItem = parameters.Item.SplitQuantity(parameters.Quantity);

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Assignment,
			parameters.OperationContext);
		OperationId operationId = await SaveOperationHistoryAsync(
			operation,
			cancellationToken);

		InventoryItem splitItem = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				parameters.Item.Data.Definition,
				parameters.Quantity,
				operation),
			cancellationToken: cancellationToken);

		Inventory updatedInventory = parameters.Inventory
			.UpdateItem(parameters.Item, remainingItem)
			.PlaceItem(splitItem);

		InventoryOperationEntry sourceEntry = operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.SplitSource,
			parameters.Quantity);
		InventoryOperationEntry resultEntry = operation.CreateEntry(
			splitItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Creation,
			parameters.Quantity);

		await AppendOperationEntriesHistoryAsync(
			[sourceEntry, resultEntry],
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(remainingItem, cancellationToken);
		_ = await inventoryRepository.SaveAsync(updatedInventory, cancellationToken);

		return new InventoryOperationResult<InventoryItem>(splitItem, operationId);
	}
}
