using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Copy;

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
