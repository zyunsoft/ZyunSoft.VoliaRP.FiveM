using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies;

/// <summary>
/// Правило фічі для перенесення предмета між інвентарями.
/// </summary>
public interface IInventoryItemTransferRule
{
	Task EnsureAllowedAsync(
		InventoryItem item,
		Inventory source,
		Inventory target,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default);
}
