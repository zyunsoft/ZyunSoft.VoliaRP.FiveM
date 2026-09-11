using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Copy;

/// <summary>
/// Параметри копіювання предмета в інший інвентарь.
/// </summary>
public sealed record InventoryItemCopyParameters(
	Inventory SourceInventory,
	InventoryItem Item,
	Inventory TargetInventory,
	bool CheckOwnership,
	InventoryOperationContext OperationContext,
	int? TargetSlotIndex = null);
