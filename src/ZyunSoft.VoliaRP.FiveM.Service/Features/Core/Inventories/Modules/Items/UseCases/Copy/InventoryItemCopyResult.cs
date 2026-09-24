using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Copy;

/// <summary>
/// Результат копіювання предмета.
/// </summary>
public sealed record InventoryItemCopyResult(
	InventoryItem Item,
	InventoryItemCopyMode Mode,
	ItemInstanceId SourceItemId,
	InventoryId SourceInventoryId,
	InventoryId TargetInventoryId);
