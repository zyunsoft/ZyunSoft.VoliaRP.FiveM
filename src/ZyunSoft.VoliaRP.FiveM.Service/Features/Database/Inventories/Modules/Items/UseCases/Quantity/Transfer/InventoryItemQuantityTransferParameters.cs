using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Transfer;

/// <summary>
/// Параметри перенесення частини кількості між існуючими предметами.
/// </summary>
public sealed record InventoryItemQuantityTransferParameters(
	Inventory SourceInventory,
	InventoryItem SourceItem,
	Inventory TargetInventory,
	InventoryItem TargetItem,
	bool CheckSourceOwnership,
	bool CheckTargetOwnership,
	long Quantity,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
