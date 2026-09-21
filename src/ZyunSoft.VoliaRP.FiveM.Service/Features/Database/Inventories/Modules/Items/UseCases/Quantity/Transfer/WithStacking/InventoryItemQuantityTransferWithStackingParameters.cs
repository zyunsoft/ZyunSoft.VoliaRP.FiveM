using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Transfer.WithStacking;

/// <summary>
/// Параметри перенесення кількості з пріоритетним об'єднанням у стос.
/// </summary>
public sealed record InventoryItemQuantityTransferWithStackingParameters(
	Inventory SourceInventory,
	InventoryItem SourceItem,
	Inventory TargetInventory,
	bool CheckSourceOwnership,
	long Quantity,
	InventoryOperationContext OperationContext,
	bool SaveHistory,
	int? TargetSlotIndex = null);
