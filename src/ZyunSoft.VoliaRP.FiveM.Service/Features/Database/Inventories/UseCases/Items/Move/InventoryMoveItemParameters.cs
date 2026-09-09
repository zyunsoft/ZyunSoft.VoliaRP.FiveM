using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Move;

/// <summary>
/// Параметри переміщення повного стосу предмета.
/// </summary>
public sealed record InventoryMoveItemParameters(
	InventoryItem Item,
	Inventory SourceInventory,
	Inventory TargetInventory,
	int TargetSlotIndex,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	InventoryOperationHistoryMode HistoryMode);
