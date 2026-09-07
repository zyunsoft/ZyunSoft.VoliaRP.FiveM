using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Item;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfer;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation;

/// <summary>
/// Операція над предметами та її журнал переміщень.
/// </summary>
public sealed record ItemOperation(
	ItemOperationId Id,
	short Type,
	short? SourceType,
	long? SourceId,
	short? ActorType,
	long? ActorId,
	DateTimeOffset CreatedAt,
	IReadOnlyList<ItemOperationItem> Items,
	IReadOnlyList<ItemTransfer> Transfers);
