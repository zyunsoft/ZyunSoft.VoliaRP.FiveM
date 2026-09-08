using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

/// <summary>
/// Дані екземпляра предмета без його ідентичності.
/// </summary>
public sealed record InventoryItemData(
	InventoryItemDefinitionId InventoryItemDefinitionId,
	int Quantity,
	InventoryOperationId CreatedByInventoryOperationId,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
