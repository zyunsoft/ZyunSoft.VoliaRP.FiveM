using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

/// <summary>
/// Репозиторій операцій над предметами та їх журналів.
/// </summary>
public abstract class InventoryOperationRepository
{
	public abstract Task<InventoryOperation?> FindByIdAsync(
		InventoryOperationId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryOperation> SaveAsync(
		InventoryOperation operation,
		CancellationToken cancellationToken = default);
}
