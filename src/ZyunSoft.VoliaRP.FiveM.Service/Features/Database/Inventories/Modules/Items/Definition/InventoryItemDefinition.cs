using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition;

/// <summary>
/// Каталожне визначення предмета.
/// </summary>
public sealed record InventoryItemDefinition(
	InventoryItemDefinitionId? Id,
	string Code,
	short Type,
	long UnitWeightGrams,
	bool IsStackable,
	int MaxStackQuantity,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
