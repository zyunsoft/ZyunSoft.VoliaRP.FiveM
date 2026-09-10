using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases;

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
