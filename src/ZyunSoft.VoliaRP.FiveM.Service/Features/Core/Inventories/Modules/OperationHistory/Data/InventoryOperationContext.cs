namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Контекст, який описує джерело та актора інвентарної операції.
/// </summary>
public sealed record InventoryOperationContext(
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId);
