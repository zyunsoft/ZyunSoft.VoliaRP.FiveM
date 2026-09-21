using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

/// <summary>
/// Репозиторій операцій над предметами та їх журналів.
/// </summary>
public abstract class InventoryOperationRepository
{
	public abstract Task AppendEntryAsync(
		InventoryOperationEntry entry,
		CancellationToken cancellationToken = default);

	public abstract Task AppendEntriesAsync(
		IReadOnlyList<InventoryOperationEntry> entries,
		CancellationToken cancellationToken = default);

	public abstract Task AppendTransferAsync(
		InventoryItemTransfer transfer,
		CancellationToken cancellationToken = default);

	public abstract Task AppendTransfersAsync(
		IReadOnlyList<InventoryItemTransfer> transfers,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryOperation> GetByIdAsync(
		OperationId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryOperation> SaveAsync(
		InventoryOperation operation,
		CancellationToken cancellationToken = default);
}
