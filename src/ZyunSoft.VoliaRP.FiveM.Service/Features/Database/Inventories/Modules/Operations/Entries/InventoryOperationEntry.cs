using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Entries;

/// <summary>
/// Участь конкретного екземпляра предмета в операції.
/// </summary>
public sealed record InventoryOperationEntry(
	InventoryOperationId InventoryOperationId,
	InventoryItemInstanceId InventoryItemInstanceId,
	short Direction,
	int Quantity,
	DateTimeOffset CreatedAt);
