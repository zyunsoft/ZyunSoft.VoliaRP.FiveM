using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance;

/// <summary>
/// Конкретний екземпляр предмета.
/// </summary>
public sealed record ItemInstance(
	ItemInstanceId? Id,
	ItemDefinitionId DefinitionId,
	int Quantity,
	short Status,
	ItemOperationId CreatedByOperationId,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
