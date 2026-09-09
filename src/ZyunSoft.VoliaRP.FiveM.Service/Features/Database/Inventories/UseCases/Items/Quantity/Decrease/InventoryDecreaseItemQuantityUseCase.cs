using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Decrease;

/// <summary>
/// Зменшує кількість предмета та фіксує це в журналі операцій.
/// </summary>
public sealed class InventoryDecreaseItemQuantityUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventorySaveOperationHistoryCommand inventorySaveOperationHistoryCommand,
	InventoryUpdateCommand inventoryUpdateCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork)
{
	public Task<InventoryItem> ExecuteAsync(
		InventoryDecreaseItemQuantityParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => DecreaseAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItem> DecreaseAsync(
		InventoryDecreaseItemQuantityParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryItem decreasedItem = parameters.Item.DecreaseQuantity(parameters.Quantity);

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
			parameters.Quantity));

		await inventorySaveOperationHistoryCommand.ExecuteAsync(
			operation,
			parameters.HistoryMode,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(
			decreasedItem,
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventoryUpdateCommand.Execute(
				parameters.Inventory,
				parameters.Item,
				decreasedItem),
			cancellationToken);

		return decreasedItem;
	}
}
