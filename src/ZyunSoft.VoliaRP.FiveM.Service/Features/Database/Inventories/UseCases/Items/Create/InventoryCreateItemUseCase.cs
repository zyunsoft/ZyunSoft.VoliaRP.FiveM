using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.AppendEntry;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;

/// <summary>
/// Створює новий екземпляр предмета та записує операцію його створення.
/// </summary>
public sealed class InventoryCreateItemUseCase(
	InventoryItemRepository inventoryItemRepository,
	InventorySaveOperationHistoryCommand inventorySaveOperationHistoryCommand,
	InventoryAppendOperationEntryHistoryCommand inventoryAppendOperationEntryHistoryCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork)
{
	public Task<InventoryItem> ExecuteAsync(
		InventoryCreateItemParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => CreateAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItem> CreateAsync(
		InventoryCreateItemParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Creation,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);

		await inventorySaveOperationHistoryCommand.ExecuteAsync(
			operation,
			InventoryOperationHistoryMode.Required,
			cancellationToken);

		InventoryItem item = await inventoryItemRepository.SaveAsync(
			parameters.DefinitionCode,
			parameters.Quantity,
			operation,
			cancellationToken);

		_ = await inventoryRepository.SaveAsync(
			parameters.Inventory.PlaceItem(item),
			cancellationToken);

		InventoryOperationEntry entry = operation.CreateEntry(
			item,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Creation);
		operation.AddEntry(entry);

		await inventoryAppendOperationEntryHistoryCommand.ExecuteAsync(
			entry,
			InventoryOperationHistoryMode.Required,
			cancellationToken);

		return item;
	}
}
