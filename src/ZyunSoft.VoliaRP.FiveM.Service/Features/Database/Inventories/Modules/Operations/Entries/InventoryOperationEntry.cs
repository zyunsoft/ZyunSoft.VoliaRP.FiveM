using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Item;

/// <summary>
/// Участь конкретного екземпляра предмета в операції.
/// </summary>
public sealed record ItemOperationItem(
	ItemOperationId OperationId,
	ItemInstanceId ItemInstanceId,
	short Direction,
	int Quantity,
	DateTimeOffset CreatedAt);
