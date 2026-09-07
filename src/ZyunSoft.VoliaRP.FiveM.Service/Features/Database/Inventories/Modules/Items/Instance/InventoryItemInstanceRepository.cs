using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance;

/// <summary>
/// Репозиторій конкретних екземплярів предметів.
/// </summary>
public abstract class InventoryItemInstanceRepository
{
	public abstract Task<InventoryItemInstance?> FindByIdAsync(
		InventoryItemInstanceId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItemInstance> SaveAsync(
		InventoryItemInstance instance,
		CancellationToken cancellationToken = default);
}
