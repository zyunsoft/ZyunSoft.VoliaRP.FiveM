namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Причина участі екземпляра предмета в операції.
/// </summary>
public enum InventoryOperationEntryReason : short
{
	Creation = 1,
	Transfer = 2,
	StackMerged = 3,
	StackReceived = 4,
	Removal = 5,
	SplitSource = 6,
	SplitResult = 7,
	Increase = 8,
	TransferSource = 9,
	TransferTarget = 10,
	Update = 11,
	Restoration = 12,
	Decrease = 13,
	CopySource = 14,
	CopyResult = 15
}
