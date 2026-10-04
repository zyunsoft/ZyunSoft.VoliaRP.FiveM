namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Результат операції, яка не повертає окремий агрегат.
/// </summary>
public sealed record InventoryOperationResult(OperationId? OperationId);

/// <summary>
/// Результат операції з оновленим значенням та ідентифікатором операції.
/// </summary>
public sealed record InventoryOperationResult<T>(
	T Value,
	OperationId? OperationId);
