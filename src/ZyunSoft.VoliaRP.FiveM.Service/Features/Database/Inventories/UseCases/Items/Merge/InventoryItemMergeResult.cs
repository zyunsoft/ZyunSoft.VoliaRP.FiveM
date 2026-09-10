using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Merge;

/// <summary>
/// Оновлені предмети після об'єднання.
/// </summary>
public sealed record InventoryItemMergeResult(
	InventoryItem SourceItem,
	InventoryItem TargetItem);
