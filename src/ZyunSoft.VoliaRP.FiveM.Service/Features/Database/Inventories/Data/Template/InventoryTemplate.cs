using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;

/// <summary>
/// Незмінні правила шаблону інвентаря.
/// </summary>
public sealed record InventoryTemplate(
	InventoryOwnerType OwnerType,
	InventoryType Type,
	int? SlotCount,
	long? MaxWeightGrams,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
