using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Повний стан операції без її ідентифікатора.
/// </summary>
public sealed record InventoryOperationData(
	InventoryOperationType Type,
	InventoryOperationContext Context,
	DateTimeOffset CreatedAt,
	IReadOnlyList<InventoryOperationEntry> Entries,
	IReadOnlyList<InventoryItemTransfer> Transfers);
