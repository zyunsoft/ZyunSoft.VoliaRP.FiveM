using ZyunSoft.VoliaRP.FiveM.Service.Common.Enums.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;

/// <summary>
/// Незмінні правила шаблону інвентаря.
/// </summary>
public sealed record InventoryTemplate(
	InventoryOwnerType OwnerType,
	InventoryType Type,
	int SlotCount,
	long? MaxWeightGrams,
	bool AllowNested,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
