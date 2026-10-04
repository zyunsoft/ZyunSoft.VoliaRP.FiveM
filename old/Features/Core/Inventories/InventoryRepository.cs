using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Репозиторій агрегатів інвентарів.
/// </summary>
public abstract class InventoryRepository
{
	public abstract Task<Inventory> GetAsync(
		InventoryId id,
		CancellationToken cancellationToken = default);

	public abstract Task<Inventory> GetForUpdateAsync(
		InventoryId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryTemplate> GetTemplateAsync(
		InventoryId id,
		CancellationToken cancellationToken = default);

	public abstract Task<Inventory> SaveAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default);
}
