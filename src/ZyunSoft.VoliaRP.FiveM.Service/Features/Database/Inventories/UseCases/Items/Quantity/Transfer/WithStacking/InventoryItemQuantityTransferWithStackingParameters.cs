using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.WithStacking;

/// <summary>
/// Параметри перенесення кількості з пріоритетним об'єднанням у стос.
/// </summary>
public sealed record InventoryItemQuantityTransferWithStackingParameters(
	Inventory SourceInventory,
	InventoryItem SourceItem,
	Inventory TargetInventory,
	bool CheckSourceOwnership,
	int Quantity,
	InventoryOperationContext OperationContext,
	bool SaveHistory,
	int? TargetSlotIndex = null);
