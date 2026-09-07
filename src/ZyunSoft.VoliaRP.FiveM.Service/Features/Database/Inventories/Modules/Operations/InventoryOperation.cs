using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

/// <summary>
/// Операція над предметами та її журнал переміщень.
/// </summary>
public sealed record InventoryOperation(
	InventoryOperationId Id,
	short Type,
	short? SourceType,
	long? SourceId,
	short? ActorType,
	long? ActorId,
	DateTimeOffset CreatedAt,
	IReadOnlyList<InventoryOperationEntry> Entries,
	IReadOnlyList<InventoryTransfer> Transfers);
