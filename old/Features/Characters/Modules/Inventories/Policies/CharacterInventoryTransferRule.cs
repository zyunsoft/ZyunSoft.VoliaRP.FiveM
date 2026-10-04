using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Policies;

/// <summary>
/// Предмет персонажа залишається в інвентарі свого власника.
/// </summary>
public sealed class CharacterInventoryTransferRule : IInventoryItemTransferRule
{
	public Task EnsureAllowedAsync(
		InventoryItem item,
		Inventory source,
		Inventory target,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		if (source.Id != target.Id &&
			item.Data.Definition.Type == Character.ItemType)
		{
			throw new CharacterInventoryTransferNotAllowedException();
		}

		return Task.CompletedTask;
	}
}
