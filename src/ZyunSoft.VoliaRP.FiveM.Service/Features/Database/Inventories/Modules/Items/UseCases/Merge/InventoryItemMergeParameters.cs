using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Merge;

/// <summary>
/// Параметри об'єднання двох сумісних предметів.
/// </summary>
public sealed record InventoryItemMergeParameters(
	Inventory SourceInventory,
	InventoryItem SourceItem,
	Inventory TargetInventory,
	InventoryItem TargetItem,
	bool CheckSourceOwnership,
	bool CheckTargetOwnership,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
