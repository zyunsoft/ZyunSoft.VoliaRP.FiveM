using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;

/// <summary>
/// Повний стан інвентаря без його складеного ідентифікатора.
/// </summary>
public sealed record InventoryData(
	InventoryTemplate Template,
	long CurrentWeightGrams,
	IReadOnlyList<InventoryContent> Contents,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt);
