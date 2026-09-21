using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.EnsureEmpty.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.EnsureEmpty;

/// <summary>
/// Гарантує, що інвентарь не містить предметів.
/// </summary>
public sealed class InventoryEnsureEmptyUseCase(
	InventoryRepository inventoryRepository)
{
	public async Task ExecuteAsync(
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
