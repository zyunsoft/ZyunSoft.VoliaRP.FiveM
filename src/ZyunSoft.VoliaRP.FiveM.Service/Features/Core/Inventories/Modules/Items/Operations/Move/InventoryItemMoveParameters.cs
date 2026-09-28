using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Move;

/// <summary>
/// Параметри переміщення повного стосу предмета у вільний слот.
/// </summary>
public sealed record InventoryItemMoveParameters(
	ItemInstanceId ItemId,
	InventoryId SourceInventoryId,
	InventoryId TargetInventoryId,
	int TargetSlotIndex,
	InventoryOperationContext OperationContext);
