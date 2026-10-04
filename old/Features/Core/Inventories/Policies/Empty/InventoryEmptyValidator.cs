using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Policies.Empty;

/// <summary>
/// Перевіряє, що інвентарь не містить предметів.
/// </summary>
public sealed class InventoryEmptyValidator(InventoryRepository inventoryRepository)
{
	public async Task EnsureAsync(
		InventoryId inventoryId,
		CancellationToken cancellationToken = default)
	{
		Inventory inventory;
		try
		{
			inventory = await inventoryRepository.GetAsync(
				inventoryId,
				cancellationToken);
		}
		catch (InventoryRequiredException)
		{
			return;
		}

		if (inventory.Data.Contents.Count > 0)
		{
			throw new InventoryNotEmptyException();
		}
	}
}
