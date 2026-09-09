using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Increase;

/// <summary>
/// Збільшує кількість активного предмета та фіксує це в журналі операцій.
/// </summary>
public sealed class InventoryIncreaseItemQuantityUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventorySaveOperationHistoryCommand inventorySaveOperationHistoryCommand,
	InventoryUpdateCommand inventoryUpdateCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork)
{
	public Task<InventoryItem> ExecuteAsync(
		InventoryIncreaseItemQuantityParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => IncreaseAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItem> IncreaseAsync(
		InventoryIncreaseItemQuantityParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryItem increasedItem = parameters.Item.AddQuantity(parameters.Quantity);

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Assignment,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
		operation.AddEntry(operation.CreateEntry(
			increasedItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Increase,
			parameters.Quantity));

		await inventorySaveOperationHistoryCommand.ExecuteAsync(
			operation,
			parameters.HistoryMode,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(
			increasedItem,
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventoryUpdateCommand.Execute(
				parameters.Inventory,
				parameters.Item,
				increasedItem),
			cancellationToken);

		return increasedItem;
	}
}
