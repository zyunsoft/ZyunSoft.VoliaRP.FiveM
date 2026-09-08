using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

/// <summary>
/// Репозиторій конкретних екземплярів предметів.
/// </summary>
public abstract class InventoryItemRepository
{
	public abstract Task<InventoryItemDefinition?> FindDefinitionByIdAsync(
		InventoryItemDefinitionId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItemDefinition?> FindDefinitionByCodeAsync(
		string code,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItemDefinition> SaveDefinitionAsync(
		string code,
		InventoryItemType type,
		long unitWeightGrams,
		bool isStackable,
		int maxStackQuantity,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt,
		InventoryItemDefinitionId? id = null,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItem?> FindByIdAsync(
		InventoryItemInstanceId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItem> SaveAsync(
		InventoryItemData data,
		InventoryItemInstanceId? id = null,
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
