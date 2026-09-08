using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

/// <summary>
/// Участь конкретного екземпляра предмета в операції.
/// </summary>
public sealed record InventoryOperationEntry(
	InventoryOperationId InventoryOperationId,
	InventoryItemInstanceId InventoryItemInstanceId,
	InventoryOperationEntryDirection Direction,
	int Quantity,
	DateTimeOffset CreatedAt);
