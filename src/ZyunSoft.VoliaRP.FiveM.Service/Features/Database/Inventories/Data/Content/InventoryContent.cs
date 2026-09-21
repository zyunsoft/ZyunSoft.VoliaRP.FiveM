using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;

/// <summary>
/// Розміщення конкретного екземпляра предмета в інвентарі.
/// </summary>
public sealed record InventoryContent(
	ItemInstanceId ItemInstanceId,
	int SlotIndex,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
