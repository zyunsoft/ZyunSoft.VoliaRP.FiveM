namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

/// <summary>
/// Результат use case, який не повертає окремий агрегат.
/// </summary>
public sealed record InventoryOperationResult(OperationId? OperationId);

/// <summary>
/// Результат use case з оновленим значенням ідентифікатором операції.
/// </summary>
public sealed record InventoryOperationResult<T>(
	T Value,
	OperationId? OperationId);
