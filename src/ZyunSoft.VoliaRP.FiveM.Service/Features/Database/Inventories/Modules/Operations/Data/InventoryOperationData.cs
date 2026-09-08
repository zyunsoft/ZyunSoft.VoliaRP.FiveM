using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

/// <summary>
/// Повний стан операції без її ідентифікатора.
/// </summary>
public sealed record InventoryOperationData(
	InventoryOperationType Type,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	DateTimeOffset CreatedAt,
	IReadOnlyList<InventoryOperationEntry> Entries,
	IReadOnlyList<InventoryItemTransfer> Transfers);
