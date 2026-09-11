using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Copy;

/// <summary>
/// Копіює предмет або додає його кількість до сумісного стосу в цільовому інвентарі.
/// </summary>
public sealed class InventoryItemCopyWithStackingUseCase(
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
	public Task<InventoryOperationResult<InventoryItemCopyResult>> ExecuteAsync(
		InventoryItemCopyParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => CopyWithStackingAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItemCopyResult>> CopyWithStackingAsync(
		InventoryItemCopyParameters parameters,
		CancellationToken cancellationToken)
	{
		if (parameters.Item.IsRemoved)
		{
			throw new InventoryItemNotFoundException();
		}

		await EnsureItemOwnershipAsync(
			parameters.Item.Id,
			parameters.SourceInventory.Id,
			parameters.CheckOwnership,
			cancellationToken);

		InventoryItem? targetItem = await FindStackTargetAsync(
			parameters,
			cancellationToken);
		return targetItem is null
			? await CreateCopyAsync(parameters, cancellationToken)
			: await IncreaseTargetAsync(parameters, targetItem, cancellationToken);
	}

	private async Task<InventoryItem?> FindStackTargetAsync(
		InventoryItemCopyParameters parameters,
		CancellationToken cancellationToken)
	{
		IReadOnlyList<InventoryItem> candidates = await inventoryItemRepository.FindByTypeAsync(
			parameters.TargetInventory.Id,
			parameters.Item.Data.Definition.Type,
			includeRemoved: false,
			definitionCodes: [parameters.Item.Data.Definition.Code],
			cancellationToken: cancellationToken);

		foreach (InventoryItem candidate in candidates)
		{
			if (candidate.Id == parameters.Item.Id ||
				!candidate.CanStackWith(parameters.Item) ||
				!candidate.CanAddQuantity(parameters.Item.Data.Quantity))
			{
				continue;
			}

			InventoryItem lockedCandidate = await inventoryItemRepository.GetForUpdateAsync(
				candidate.Id,
				cancellationToken);
			if (lockedCandidate.Id != parameters.Item.Id &&
				lockedCandidate.CanStackWith(parameters.Item) &&
				lockedCandidate.CanAddQuantity(parameters.Item.Data.Quantity))
			{
				return lockedCandidate;
			}
		}

		return null;
	}

	private async Task<InventoryOperationResult<InventoryItemCopyResult>> IncreaseTargetAsync(
		InventoryItemCopyParameters parameters,
		InventoryItem targetItem,
		CancellationToken cancellationToken)
	{
		InventoryItem increasedTarget = targetItem.AddQuantity(parameters.Item.Data.Quantity);
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Copy,
			parameters.OperationContext);
		OperationId operationId = await SaveOperationHistoryAsync(
			operation,
			cancellationToken);

		InventoryOperationEntry sourceEntry = operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Unchanged,
			InventoryOperationEntryReason.CopySource,
			parameters.Item.Data.Quantity);
		InventoryOperationEntry targetEntry = operation.CreateEntry(
			increasedTarget,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.CopyResult,
			parameters.Item.Data.Quantity);

		await AppendOperationEntriesHistoryAsync(
			[sourceEntry, targetEntry],
			cancellationToken);
		_ = await inventoryItemRepository.SaveAsync(increasedTarget, cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventoryUpdateCommand.Execute(
				parameters.TargetInventory,
				targetItem,
				increasedTarget),
			cancellationToken);

		return new InventoryOperationResult<InventoryItemCopyResult>(
			new InventoryItemCopyResult(
				increasedTarget,
				InventoryItemCopyMode.Stacked,
				parameters.Item.Id,
				parameters.SourceInventory.Id,
				parameters.TargetInventory.Id),
			operationId);
	}

	private async Task<InventoryOperationResult<InventoryItemCopyResult>> CreateCopyAsync(
		InventoryItemCopyParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Copy,
			parameters.OperationContext);
		OperationId operationId = await SaveOperationHistoryAsync(
			operation,
			cancellationToken);

		InventoryItem copiedItem = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				parameters.Item.Data.Definition,
				parameters.Item.Data.Quantity,
				operation),
			cancellationToken: cancellationToken);

		Inventory updatedTargetInventory = parameters.TargetSlotIndex is { } targetSlotIndex
			? parameters.TargetInventory.PlaceItem(copiedItem, targetSlotIndex)
			: parameters.TargetInventory.PlaceItem(copiedItem);

		InventoryOperationEntry sourceEntry = operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Unchanged,
			InventoryOperationEntryReason.CopySource,
			parameters.Item.Data.Quantity);
		InventoryOperationEntry copiedEntry = operation.CreateEntry(
			copiedItem,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.CopyResult,
			copiedItem.Data.Quantity);

		await AppendOperationEntriesHistoryAsync(
			[sourceEntry, copiedEntry],
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			updatedTargetInventory,
			cancellationToken);

		return new InventoryOperationResult<InventoryItemCopyResult>(
			new InventoryItemCopyResult(
				copiedItem,
				InventoryItemCopyMode.Created,
				parameters.Item.Id,
				parameters.SourceInventory.Id,
				parameters.TargetInventory.Id),
			operationId);
	}
}
