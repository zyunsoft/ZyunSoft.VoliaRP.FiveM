using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Move;

/// <summary>
/// Переміщує предмет у вільний слот одного або іншого інвентаря.
/// </summary>
public sealed class InventoryItemMoveUseCase(
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand,
	InventoryRepository inventoryRepository,
	IUnitOfWork unitOfWork,
	InventoryOperationRepository inventoryOperationRepository)
	: InventoryOwnedItemUseCase(
		inventoryOperationRepository,
		inventoryItemEnsureOwnershipCommand)
{
	public Task<InventoryOperationResult> ExecuteAsync(
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => MoveAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult> MoveAsync(
		InventoryItemMoveParameters parameters,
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

		return parameters.SourceInventory.Id == parameters.TargetInventory.Id
			? await MoveWithinInventoryAsync(parameters, cancellationToken)
			: await MoveBetweenInventoriesAsync(parameters, cancellationToken);
	}

	private async Task<InventoryOperationResult> MoveWithinInventoryAsync(
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryContent? targetContent = parameters.SourceInventory.GetContentAt(
			parameters.TargetSlotIndex);
		if (targetContent is not null)
		{
			if (targetContent.ItemInstanceId == parameters.Item.Id)
			{
				return new InventoryOperationResult(null);
			}

			throw new InventorySlotOccupiedException();
		}

		_ = await inventoryRepository.SaveAsync(
			parameters.SourceInventory.MoveItem(
				parameters.Item,
				parameters.TargetSlotIndex),
			cancellationToken);

		return new InventoryOperationResult(null);
	}

	private async Task<InventoryOperationResult> MoveBetweenInventoriesAsync(
		InventoryItemMoveParameters parameters,
		CancellationToken cancellationToken)
	{
		if (parameters.TargetInventory.GetContentAt(parameters.TargetSlotIndex) is not null)
		{
			throw new InventorySlotOccupiedException();
		}

		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Transfer,
			parameters.OperationContext);
		operation.AddEntry(operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Decrease,
			InventoryOperationEntryReason.Transfer,
			parameters.Item.Data.Quantity));
		operation.AddEntry(operation.CreateEntry(
			parameters.Item,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Transfer,
			parameters.Item.Data.Quantity));
		operation.AddTransfer(operation.CreateTransfer(
			parameters.Item,
			parameters.SourceInventory.Id,
			parameters.TargetInventory.Id,
			InventoryItemTransferReason.Transfer,
			parameters.Item.Data.Quantity));

		OperationId? operationId = await SaveOperationHistoryAsync(
			operation,
			parameters.SaveHistory,
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			parameters.SourceInventory.RemoveItem(parameters.Item),
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			parameters.TargetInventory.PlaceItem(
				parameters.Item,
				parameters.TargetSlotIndex),
			cancellationToken);

		return new InventoryOperationResult(operationId);
	}
}
