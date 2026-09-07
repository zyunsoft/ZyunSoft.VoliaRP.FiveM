using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation;

/// <summary>
/// Репозиторій операцій над предметами та їх журналів.
/// </summary>
public abstract class ItemOperationRepository
{
	public abstract Task<ItemOperation?> FindByIdAsync(
		ItemOperationId id,
		CancellationToken cancellationToken = default);

	public abstract Task<ItemOperation> SaveAsync(
		ItemOperation operation,
		CancellationToken cancellationToken = default);
}
