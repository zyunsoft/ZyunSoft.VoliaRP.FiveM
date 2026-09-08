using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

/// <summary>
/// Факт переміщення предмета між інвентарями.
/// </summary>
public sealed record InventoryItemTransfer(
	InventoryItemTransferId Id,
	InventoryOperationId InventoryOperationId,
	InventoryItemInstanceId InventoryItemInstanceId,
	int Quantity,
	InventoryId From,
	InventoryId To,
	InventoryItemTransferReason Reason,
	DateTimeOffset CreatedAt);
