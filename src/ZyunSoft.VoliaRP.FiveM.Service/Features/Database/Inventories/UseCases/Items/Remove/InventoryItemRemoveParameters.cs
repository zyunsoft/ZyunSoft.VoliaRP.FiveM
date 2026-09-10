using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Remove;

/// <summary>
/// Параметри повного вилучення предмета з інвентаря.
/// </summary>
public sealed record InventoryItemRemoveParameters(
	Inventory Inventory,
	InventoryItem Item,
	bool CheckOwnership,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
