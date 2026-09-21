using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Move;

/// <summary>
/// Параметри переміщення повного стосу предмета у вільний слот.
/// </summary>
public sealed record InventoryItemMoveParameters(
	InventoryItem Item,
	Inventory SourceInventory,
	Inventory TargetInventory,
	int TargetSlotIndex,
	bool CheckOwnership,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
