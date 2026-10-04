using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Content;

/// <summary>
/// Розміщення конкретного екземпляра предмета в інвентарі.
/// </summary>
public sealed record InventoryContent(
	ItemInstanceId ItemInstanceId,
	int SlotIndex,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
