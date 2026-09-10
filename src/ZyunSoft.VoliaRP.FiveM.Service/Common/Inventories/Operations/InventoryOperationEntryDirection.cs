namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

/// <summary>
/// Напрямок зміни кількості предмета в межах операції.
/// </summary>
public enum InventoryOperationEntryDirection : short
{
	Increase = 1,
	Decrease = 2,
	Unchanged = 3
}
