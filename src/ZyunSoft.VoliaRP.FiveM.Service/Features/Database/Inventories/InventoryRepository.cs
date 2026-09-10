using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;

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

	public abstract Task<bool> IsItemOwnedByAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		CancellationToken cancellationToken = default);

	public abstract Task<Inventory> SaveAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default);
}
