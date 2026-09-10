using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Move;

/// <summary>
/// Параметри переміщення повного стосу предмета у вільний слот.
/// </summary>
public sealed record InventoryItemMoveParameters(
	InventoryItem Item,
	Inventory SourceInventory,
	Inventory TargetInventory,
	int TargetSlotIndex,
	bool CheckOwnership,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
