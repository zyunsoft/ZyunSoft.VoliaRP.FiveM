using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Create;

/// <summary>
/// Параметри створення екземпляра предмета.
/// </summary>
public sealed record InventoryItemCreateParameters(
	Inventory Inventory,
	string DefinitionCode,
	long Quantity,
	InventoryOperationContext OperationContext);
