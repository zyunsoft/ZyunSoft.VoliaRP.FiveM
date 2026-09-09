using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

/// <summary>
/// Участь конкретного екземпляра предмета в операції.
/// </summary>
public sealed record InventoryOperationEntry(
	OperationId OperationId,
	ItemInstanceId ItemInstanceId,
	InventoryOperationEntryDirection Direction,
	InventoryOperationEntryReason Reason,
	int Quantity,
	DateTimeOffset CreatedAt);
