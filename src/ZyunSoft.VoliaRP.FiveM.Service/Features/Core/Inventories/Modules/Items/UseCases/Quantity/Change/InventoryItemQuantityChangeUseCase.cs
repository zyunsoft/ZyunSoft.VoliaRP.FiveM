using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Quantity.Change;

/// <summary>
/// Змінює кількість активного предмета без неявного вилучення.
/// </summary>
public sealed class InventoryItemQuantityChangeUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemOwnershipValidator inventoryItemOwnershipValidator,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemUseCase(inventoryOperationRepository)
{
	public Task<InventoryOperationResult<InventoryItem>> ExecuteAsync(
		InventoryItemQuantityChangeParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => ChangeAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItem>> ChangeAsync(
		InventoryItemQuantityChangeParameters parameters,
		CancellationToken cancellationToken)
	{
		await inventoryItemOwnershipValidator.EnsureIfRequiredAsync(
			parameters.Item.Id,
			parameters.Inventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		if (parameters.QuantityDelta == 0)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		var isIncrease = parameters.QuantityDelta > 0;
		InventoryItem changedItem = isIncrease
			? parameters.Item.AddQuantity(parameters.QuantityDelta)
			: parameters.Item.DecreaseQuantity(checked(-parameters.QuantityDelta));

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.QuantityChange,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			changedItem,
			isIncrease
				? InventoryOperationEntryDirection.Increase
				: InventoryOperationEntryDirection.Decrease,
			isIncrease
				? InventoryOperationEntryReason.Increase
				: InventoryOperationEntryReason.Decrease,
			Math.Abs(parameters.QuantityDelta)));

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(changedItem, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			parameters.Inventory.UpdateItem(
				parameters.Item,
				changedItem),
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(changedItem, operationId);
	}
}
