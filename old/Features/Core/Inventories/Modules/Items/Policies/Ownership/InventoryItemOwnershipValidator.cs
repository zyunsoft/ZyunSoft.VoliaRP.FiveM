using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership;

/// <summary>
/// Перевіряє, що предмет належить вказаному інвентарю або його вкладеному інвентарю.
/// </summary>
public sealed class InventoryItemOwnershipValidator(
	InventoryItemRepository inventoryItemRepository)
{
	public async Task EnsureAsync(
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

	public Task EnsureIfRequiredAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		bool required,
		CancellationToken cancellationToken = default)
	{
		return required
			? EnsureAsync(itemInstanceId, inventoryId, cancellationToken)
			: Task.CompletedTask;
	}
}
