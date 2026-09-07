using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Transfer;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfer;

/// <summary>
/// Факт переміщення предмета між інвентарями.
/// </summary>
public sealed record ItemTransfer(
	ItemTransferId Id,
	ItemOperationId OperationId,
	ItemInstanceId ItemInstanceId,
	int Quantity,
	InventoryId From,
	InventoryId To,
	short Reason,
	DateTimeOffset CreatedAt);
