using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Restore;

/// <summary>
/// Відновлює вилучений екземпляр предмета у тому самому інвентарі.
/// </summary>
public sealed class InventoryItemRestoreUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemUseCase(inventoryOperationRepository)
{
	public Task<InventoryOperationResult<InventoryItem>> ExecuteAsync(
		InventoryItemRestoreParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => RestoreAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItem>> RestoreAsync(
		InventoryItemRestoreParameters parameters,
		CancellationToken cancellationToken)
	{
		await inventoryItemOwnershipValidator.EnsureIfRequiredAsync(
			parameters.Item.Id,
			parameters.Inventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		InventoryItem restoredItem = parameters.Item.RestoreQuantity(parameters.Quantity);
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Restoration,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			restoredItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Restoration,
			parameters.Quantity));

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(restoredItem, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			parameters.Inventory.PlaceItem(restoredItem),
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(restoredItem, operationId);
	}
}
