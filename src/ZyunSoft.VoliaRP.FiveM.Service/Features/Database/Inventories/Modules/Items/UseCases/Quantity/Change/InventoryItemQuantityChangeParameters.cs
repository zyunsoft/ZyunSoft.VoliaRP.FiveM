using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Change;

/// <summary>
/// Параметри зміни кількості предмета.
/// Додатне значення збільшує кількість, від'ємне — зменшує.
/// </summary>
public sealed record InventoryItemQuantityChangeParameters(
	Inventory Inventory,
	InventoryItem Item,
	bool CheckOwnership,
	long QuantityDelta,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
