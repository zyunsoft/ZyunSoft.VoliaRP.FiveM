using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Resolve;

/// <summary>
/// Повертає активні екземпляри предметів для операцій інвентаря.
/// </summary>
public sealed class InventoryItemResolveCommand(InventoryItemRepository inventoryItemRepository)
{
	public async Task<InventoryItem> ExecuteAsync(
		ItemInstanceId id,
		bool includeRemoved,
		CancellationToken cancellationToken = default)
	{
		InventoryItem item = await inventoryItemRepository.GetForUpdateAsync(
			id,
			cancellationToken);
		if (!includeRemoved && item.IsRemoved)
		{
			throw new InventoryItemNotFoundException();
		}

		return item;
	}
}
