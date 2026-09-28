namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Тип операції над предметами.
/// </summary>
public enum InventoryOperationType : short
{
	Creation = 1,
	Assignment = 2,
	Transfer = 3,
	Removal = 4,
	Update = 5,
	Restoration = 6,
	QuantityChange = 7,
	Merge = 8,
	Copy = 9
}
