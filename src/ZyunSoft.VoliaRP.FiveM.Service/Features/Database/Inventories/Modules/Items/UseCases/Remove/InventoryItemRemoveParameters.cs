using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Remove;

/// <summary>
/// Параметри повного вилучення предмета з інвентаря.
/// </summary>
public sealed record InventoryItemRemoveParameters(
	Inventory Inventory,
	InventoryItem Item,
	bool CheckOwnership,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
