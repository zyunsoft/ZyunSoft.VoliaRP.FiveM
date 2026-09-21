using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Split;

/// <summary>
/// Параметри розділення стосу предмета на два стоси.
/// </summary>
public sealed record InventoryItemSplitParameters(
	Inventory Inventory,
	InventoryItem Item,
	long Quantity,
	bool CheckOwnership,
	InventoryOperationContext OperationContext);
