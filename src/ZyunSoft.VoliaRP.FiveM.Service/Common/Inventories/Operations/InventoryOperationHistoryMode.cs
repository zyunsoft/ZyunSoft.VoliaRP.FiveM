namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

/// <summary>
/// Визначає, чи потрібно створювати історію операції інвентаря.
/// </summary>
public enum InventoryOperationHistoryMode : short
{
	Disabled = 0,
	Required = 1
}
