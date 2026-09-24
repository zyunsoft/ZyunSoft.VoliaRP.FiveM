using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Update;

/// <summary>
/// Параметри оновлення предмета без зміни його кількості та визначення.
/// </summary>
public sealed record InventoryItemUpdateParameters(
	InventoryItem Item,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
