using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;

/// <summary>
/// Гарантує, що предмет належить вказаному інвентарю або його вкладеному інвентарю.
/// </summary>
public sealed class InventoryItemEnsureOwnershipCommand(
	InventoryItemRepository inventoryItemRepository)
{
	public async Task ExecuteAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		CancellationToken cancellationToken = default)
	{
		if (!await inventoryItemRepository.IsOwnedByAsync(
			itemInstanceId,
			inventoryId,
			cancellationToken))
		{
			throw new InventoryItemNotOwnedException();
		}
	}
}
