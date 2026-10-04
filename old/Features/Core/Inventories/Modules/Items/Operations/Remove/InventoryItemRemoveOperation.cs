using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Remove;

/// <summary>
/// Повністю вилучає предмет з інвентаря.
/// </summary>
public sealed class InventoryItemRemoveOperation(
	InventoryItemRepository inventoryItemRepository,
	InventoryRepository inventoryRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemOperation(inventoryOperationRepository)
{
	public Task<InventoryOperationResult<InventoryItem>> ExecuteAsync(
		InventoryItemRemoveParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => RemoveAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItem>> RemoveAsync(
		InventoryItemRemoveParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory inventory = await inventoryRepository.GetForUpdateAsync(
			parameters.InventoryId,
			cancellationToken);
		InventoryItem item = await inventoryItemRepository.GetForUpdateAsync(
			parameters.ItemId,
			cancellationToken);
		await inventoryItemOwnershipValidator.EnsureAsync(
			item.Id,
			inventory.Id,
			cancellationToken);

		InventoryItem removedItem = item.Remove();
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Removal,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			item,
			inventory.Id,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.Removal,
			item.Data.Quantity));

		OperationId operationId = await SaveOperationHistoryAsync(operation, cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(removedItem, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventory.UpdateItem(
				item,
				removedItem),
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(removedItem, operationId);
	}
}
