using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;

/// <summary>
/// Розміщення конкретного екземпляра предмета в інвентарі.
/// </summary>
public sealed record InventoryContent(
	InventoryItemInstanceId InventoryItemInstanceId,
	int SlotIndex,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
