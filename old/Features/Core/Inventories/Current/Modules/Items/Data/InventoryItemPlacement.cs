using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

/// <summary>
/// Поточне розміщення предмета в інвентарі.
/// </summary>
public sealed record InventoryItemPlacement(
	InventoryItemId ItemId,
	InventoryItemType ItemType,
	InventoryAddress Inventory,
	InventorySlot? Slot,
	InventoryWeight Weight);
