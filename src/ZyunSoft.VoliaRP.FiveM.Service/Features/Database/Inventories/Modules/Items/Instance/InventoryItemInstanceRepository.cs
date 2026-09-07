using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance;

/// <summary>
/// Репозиторій конкретних екземплярів предметів.
/// </summary>
public abstract class ItemInstanceRepository
{
	public abstract Task<ItemInstance?> FindByIdAsync(
		ItemInstanceId id,
		CancellationToken cancellationToken = default);

	public abstract Task<ItemInstance> SaveAsync(
		ItemInstance instance,
		CancellationToken cancellationToken = default);
}
