using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance;

/// <summary>
/// Конкретний екземпляр предмета.
/// </summary>
public sealed record InventoryItemInstance(
	InventoryItemInstanceId? Id,
	InventoryItemDefinitionId InventoryItemDefinitionId,
	int Quantity,
	short Status,
	InventoryOperationId CreatedByInventoryOperationId,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
