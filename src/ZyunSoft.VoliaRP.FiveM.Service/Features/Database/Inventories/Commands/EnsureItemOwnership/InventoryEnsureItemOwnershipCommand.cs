using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.EnsureItemOwnership.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.EnsureItemOwnership;

/// <summary>
/// Гарантує, що предмет належить вказаному інвентарю або його вкладеному інвентарю.
/// </summary>
public sealed class InventoryEnsureItemOwnershipCommand(
	InventoryRepository inventoryRepository)
{
	public async Task ExecuteAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		CancellationToken cancellationToken = default)
	{
		if (!await inventoryRepository.IsItemOwnedByAsync(
			itemInstanceId,
			inventoryId,
			cancellationToken))
		{
			throw new InventoryItemNotOwnedException();
		}
	}
}
