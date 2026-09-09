using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Update;

/// <summary>
/// Застосовує оновлений стан предмета до інвентаря.
/// </summary>
public sealed class InventoryUpdateCommand
{
	public Inventory Execute(
		Inventory inventory,
		InventoryItem item,
		InventoryItem updatedItem)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		ArgumentNullException.ThrowIfNull(item);
		ArgumentNullException.ThrowIfNull(updatedItem);

		return updatedItem.IsRemoved
			? inventory.RemoveItem(item)
			: inventory.ReplaceItem(item, updatedItem);
	}
}
