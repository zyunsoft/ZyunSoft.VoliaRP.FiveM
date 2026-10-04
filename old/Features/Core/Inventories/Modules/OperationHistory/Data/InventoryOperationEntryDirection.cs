namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Напрямок зміни кількості предмета в межах операції.
/// </summary>
public enum InventoryOperationEntryDirection : short
{
	Increase = 1,
	Decrease = 2,
	Unchanged = 3
}
