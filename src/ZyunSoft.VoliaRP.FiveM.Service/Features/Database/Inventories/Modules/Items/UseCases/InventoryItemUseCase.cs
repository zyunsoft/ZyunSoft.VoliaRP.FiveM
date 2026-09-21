using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases;

/// <summary>
/// Спільна інфраструктура use case-ів роботи з предметами інвентаря.
/// </summary>
public abstract class InventoryItemUseCase(
	InventoryOperationRepository inventoryOperationRepository)
{
	/// <summary>
	/// Зберігає операцію, коли для сценарію увімкнено історію.
	/// </summary>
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

	/// <summary>
	/// Зберігає обов'язкову операцію та повертає її ідентифікатор.
	/// </summary>
	protected async Task<OperationId> SaveOperationHistoryAsync(
		InventoryOperation operation,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(operation);

		_ = await inventoryOperationRepository.SaveAsync(operation, cancellationToken);
		return operation.Id;
	}

	/// <summary>
	/// Додає один запис до історії операції.
	/// </summary>
	protected Task AppendOperationEntryHistoryAsync(
		InventoryOperationEntry entry,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(entry);

		return inventoryOperationRepository.AppendEntryAsync(entry, cancellationToken);
	}

	/// <summary>
	/// Пакетно додає записи до історії операції.
	/// </summary>
	protected Task AppendOperationEntriesHistoryAsync(
		IReadOnlyList<InventoryOperationEntry> entries,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(entries);

		return inventoryOperationRepository.AppendEntriesAsync(entries, cancellationToken);
	}

	/// <summary>
	/// Додає один запис переміщення до історії операції.
	/// </summary>
	protected Task AppendOperationTransferHistoryAsync(
		InventoryItemTransfer transfer,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(transfer);

		return inventoryOperationRepository.AppendTransferAsync(transfer, cancellationToken);
	}

	/// <summary>
	/// Пакетно додає записи переміщень до історії операції.
	/// </summary>
	protected Task AppendOperationTransfersHistoryAsync(
		IReadOnlyList<InventoryItemTransfer> transfers,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(transfers);

		return inventoryOperationRepository.AppendTransfersAsync(transfers, cancellationToken);
	}
}
