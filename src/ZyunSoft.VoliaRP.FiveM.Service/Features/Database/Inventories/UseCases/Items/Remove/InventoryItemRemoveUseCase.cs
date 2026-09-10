using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Remove;

/// <summary>
/// Повністю вилучає предмет з інвентаря.
/// </summary>
public sealed class InventoryItemRemoveUseCase(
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
		await EnsureItemOwnershipAsync(
			parameters.Item.Id,
			parameters.Inventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		InventoryItem removedItem = parameters.Item.Remove();
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Removal,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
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
			inventoryUpdateCommand.Execute(
				parameters.Inventory,
				parameters.Item,
				removedItem),
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(removedItem, operationId);
	}
}
