using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfers;

/// <summary>
/// Факт переміщення предмета між інвентарями.
/// </summary>
public sealed record InventoryTransfer(
	InventoryTransferId Id,
	InventoryOperationId InventoryOperationId,
	InventoryItemInstanceId InventoryItemInstanceId,
	int Quantity,
	InventoryId From,
	InventoryId To,
	short Reason,
	DateTimeOffset CreatedAt);
