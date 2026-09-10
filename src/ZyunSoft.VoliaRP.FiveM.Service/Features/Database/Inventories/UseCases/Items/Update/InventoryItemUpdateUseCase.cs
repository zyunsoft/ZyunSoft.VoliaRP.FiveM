using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;

/// <summary>
/// Оновлює предмет без зміни його кількості та записує стандартну операцію оновлення.
/// </summary>
public sealed class InventoryItemUpdateUseCase(
	InventoryItemRepository inventoryItemRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryItemUseCase(inventoryOperationRepository)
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
		InventoryItem updatedItem = parameters.Item.MarkUpdated();
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Update,
			parameters.SourceType,
			parameters.SourceId,
			parameters.ActorType,
			parameters.ActorId);
		operation.AddEntry(operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Unchanged,
			InventoryOperationEntryReason.Update));

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(updatedItem, cancellationToken);

		return new InventoryOperationResult<InventoryItem>(updatedItem, operationId);
	}
}
