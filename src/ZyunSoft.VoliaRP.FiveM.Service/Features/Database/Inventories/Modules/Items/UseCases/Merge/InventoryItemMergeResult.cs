namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Merge;

/// <summary>
/// Оновлені предмети після об'єднання.
/// </summary>
public sealed record InventoryItemMergeResult(
	InventoryItem SourceItem,
	InventoryItem TargetItem);
