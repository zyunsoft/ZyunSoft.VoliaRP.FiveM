using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;

/// <summary>
/// Репозиторій агрегатів інвентарів.
/// </summary>
public abstract class InventoryRepository
{
	public abstract Task<Inventory?> FindByIdAsync(
		InventoryId id,
		CancellationToken cancellationToken = default);

	public abstract Task<Inventory> SaveAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default);
}
