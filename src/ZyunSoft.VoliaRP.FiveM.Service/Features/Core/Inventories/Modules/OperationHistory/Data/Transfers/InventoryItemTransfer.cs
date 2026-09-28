using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;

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
