using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

/// <summary>
/// Факт переміщення предмета між інвентарями.
/// </summary>
public sealed record InventoryItemTransfer(
	InventoryItemTransferId Id,
	OperationId OperationId,
	ItemInstanceId ItemInstanceId,
	long Quantity,
	InventoryId From,
	InventoryId To,
	InventoryItemTransferReason Reason,
	DateTimeOffset CreatedAt);
