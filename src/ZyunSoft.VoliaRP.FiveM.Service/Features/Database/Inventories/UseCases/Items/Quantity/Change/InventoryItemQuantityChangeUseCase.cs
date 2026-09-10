using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Change;

/// <summary>
/// Змінює кількість активного предмета без неявного вилучення.
/// </summary>
public sealed class InventoryItemQuantityChangeUseCase(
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
		await EnsureItemOwnershipAsync(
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
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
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
			inventoryUpdateCommand.Execute(
				parameters.Inventory,
				parameters.Item,
				changedItem),
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(changedItem, operationId);
	}
}
