using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;

/// <summary>
/// Параметри оновлення предмета без зміни його кількості та визначення.
/// </summary>
public sealed record InventoryItemUpdateParameters(
	InventoryId InventoryId,
	ItemInstanceId ItemId,
	InventoryOperationContext OperationContext);
