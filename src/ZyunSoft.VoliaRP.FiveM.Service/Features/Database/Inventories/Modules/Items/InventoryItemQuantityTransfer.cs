namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

/// <summary>
/// Результат перенесення кількості між двома екземплярами одного предмета.
/// </summary>
public sealed record InventoryItemQuantityTransfer(
	InventoryItem Source,
	InventoryItem Target);
