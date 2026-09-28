using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Remove;

/// <summary>
/// Параметри повного вилучення предмета з інвентаря.
/// </summary>
public sealed record InventoryItemRemoveParameters(
	InventoryId InventoryId,
	ItemInstanceId ItemId,
	InventoryOperationContext OperationContext);
