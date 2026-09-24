using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Remove;

/// <summary>
/// Повністю вилучає предмет з інвентаря.
/// </summary>
public sealed class InventoryItemRemoveUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemUseCase(inventoryOperationRepository)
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
		await inventoryItemOwnershipValidator.EnsureIfRequiredAsync(
			parameters.Item.Id,
			parameters.Inventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		InventoryItem removedItem = parameters.Item.Remove();
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Removal,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.Removal,
			parameters.Item.Data.Quantity));

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(removedItem, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			parameters.Inventory.UpdateItem(
				parameters.Item,
				removedItem),
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(removedItem, operationId);
	}
}
