namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

/// <summary>
/// Контекст, який описує джерело та актора інвентарної операції.
/// </summary>
public sealed record InventoryOperationContext(
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId);
