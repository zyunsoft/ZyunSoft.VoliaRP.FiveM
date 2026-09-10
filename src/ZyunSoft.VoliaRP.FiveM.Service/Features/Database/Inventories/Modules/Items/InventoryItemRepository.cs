using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

/// <summary>
/// Репозиторій конкретних екземплярів предметів.
/// </summary>
public abstract class InventoryItemRepository
{
	public abstract Task<InventoryItem> GetAsync(
		ItemInstanceId id,
		CancellationToken cancellationToken = default);

	public abstract Task<IReadOnlyList<InventoryItem>> FindByTypeAsync(
		InventoryId inventoryId,
		InventoryItemType type,
		bool includeRemoved,
		IReadOnlyCollection<string> definitionCodes,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItem> GetForUpdateAsync(
		ItemInstanceId id,
		CancellationToken cancellationToken = default);

	public abstract Task<bool> IsOwnedByAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItem> SaveAsync(
		InventoryItemData data,
		ItemInstanceId? id = null,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає існуючий агрегат екземпляра предмета.
	/// </summary>
	public Task<InventoryItem> SaveAsync(
		InventoryItem item,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);

		return SaveAsync(item.Data, item.Id, cancellationToken);
	}
}
