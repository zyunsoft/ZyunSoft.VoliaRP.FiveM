using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

/// <summary>
/// Участь конкретного екземпляра предмета в операції.
/// </summary>
public sealed record InventoryOperationEntry(
	OperationId OperationId,
	ItemInstanceId ItemInstanceId,
	InventoryOperationEntryDirection Direction,
	InventoryOperationEntryReason Reason,
	long Quantity,
	DateTimeOffset CreatedAt);
