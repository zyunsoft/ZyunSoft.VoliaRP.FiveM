using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Copy;

/// <summary>
/// Результат копіювання предмета.
/// </summary>
public sealed record InventoryItemCopyResult(
	InventoryItem Item,
	InventoryItemCopyMode Mode,
	ItemInstanceId SourceItemId,
	InventoryId SourceInventoryId,
	InventoryId TargetInventoryId);
