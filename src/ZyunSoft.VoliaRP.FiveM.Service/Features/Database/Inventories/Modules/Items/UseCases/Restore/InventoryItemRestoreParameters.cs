using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Restore;

/// <summary>
/// Параметри відновлення вилученого екземпляра предмета.
/// </summary>
public sealed record InventoryItemRestoreParameters(
	Inventory Inventory,
	InventoryItem Item,
	long Quantity,
	bool CheckOwnership,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
