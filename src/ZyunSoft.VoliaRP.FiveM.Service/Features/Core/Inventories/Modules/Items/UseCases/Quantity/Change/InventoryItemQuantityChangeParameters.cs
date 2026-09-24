using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Quantity.Change;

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
