using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;

/// <summary>
/// Участь конкретного екземпляра предмета в операції.
/// </summary>
public sealed record InventoryOperationEntry(
	OperationId OperationId,
	ItemInstanceId ItemInstanceId,
	InventoryId InventoryId,
	InventoryOperationEntryDirection Direction,
	InventoryOperationEntryReason Reason,
	long Quantity,
	DateTimeOffset CreatedAt);
