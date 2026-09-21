namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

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
