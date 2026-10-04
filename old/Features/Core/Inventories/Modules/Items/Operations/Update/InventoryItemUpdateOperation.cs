using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;

/// <summary>
/// Оновлює предмет без зміни його кількості та записує стандартну операцію оновлення.
/// </summary>
public sealed class InventoryItemUpdateOperation(
	InventoryItemRepository inventoryItemRepository,
	InventoryRepository inventoryRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemOperation(inventoryOperationRepository)
{
	public Task<InventoryOperationResult<InventoryItem>> ExecuteAsync(
		InventoryItemUpdateParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => UpdateAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItem>> UpdateAsync(
		InventoryItemUpdateParameters parameters,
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
		InventoryItem updatedItem = item.MarkUpdated();
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Update,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			item,
			inventory.Id,
			InventoryOperationEntryDirection.Unchanged,
			InventoryOperationEntryReason.Update));

		OperationId operationId = await SaveOperationHistoryAsync(operation, cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(updatedItem, cancellationToken);

		return new InventoryOperationResult<InventoryItem>(updatedItem, operationId);
	}
}
