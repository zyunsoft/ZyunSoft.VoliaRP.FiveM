using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases;

/// <summary>
/// Спільна інфраструктура операційних use case-ів роботи з предметами інвентаря.
/// </summary>
public abstract class InventoryItemUseCase(
	InventoryOperationRepository inventoryOperationRepository)
{
	protected async Task<OperationId?> SaveOperationHistoryAsync(
		InventoryOperation operation,
		bool saveHistory,
		CancellationToken cancellationToken)
	{
		if (!saveHistory)
		{
			return null;
		}

		return await SaveOperationHistoryAsync(operation, cancellationToken);
	}

	protected async Task<OperationId> SaveOperationHistoryAsync(
		InventoryOperation operation,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(operation);

		_ = await inventoryOperationRepository.SaveAsync(operation, cancellationToken);
		return operation.Id;
	}

	protected Task AppendOperationEntryHistoryAsync(
		InventoryOperationEntry entry,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(entry);

		return inventoryOperationRepository.AppendEntryAsync(entry, cancellationToken);
	}

	protected Task AppendOperationEntriesHistoryAsync(
		IReadOnlyList<InventoryOperationEntry> entries,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(entries);

		return inventoryOperationRepository.AppendEntriesAsync(entries, cancellationToken);
	}

	protected Task AppendOperationTransferHistoryAsync(
		InventoryItemTransfer transfer,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(transfer);

		return inventoryOperationRepository.AppendTransferAsync(transfer, cancellationToken);
	}

	protected Task AppendOperationTransfersHistoryAsync(
		IReadOnlyList<InventoryItemTransfer> transfers,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(transfers);

		return inventoryOperationRepository.AppendTransfersAsync(transfers, cancellationToken);
	}
}
