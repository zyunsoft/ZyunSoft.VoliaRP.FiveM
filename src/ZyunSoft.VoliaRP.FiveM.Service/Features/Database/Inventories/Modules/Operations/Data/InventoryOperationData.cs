using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

/// <summary>
/// Повний стан операції без її ідентифікатора.
/// </summary>
public sealed record InventoryOperationData(
	InventoryOperationType Type,
	InventoryOperationContext Context,
	DateTimeOffset CreatedAt,
	IReadOnlyList<InventoryOperationEntry> Entries,
	IReadOnlyList<InventoryItemTransfer> Transfers);
