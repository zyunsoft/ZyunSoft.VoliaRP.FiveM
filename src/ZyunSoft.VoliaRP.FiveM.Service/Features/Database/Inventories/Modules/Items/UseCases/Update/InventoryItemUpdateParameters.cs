using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Update;

/// <summary>
/// Параметри оновлення предмета без зміни його кількості та визначення.
/// </summary>
public sealed record InventoryItemUpdateParameters(
	InventoryItem Item,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
