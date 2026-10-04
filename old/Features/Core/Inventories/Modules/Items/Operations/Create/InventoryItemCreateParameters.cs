using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

/// <summary>
/// Параметри створення екземпляра предмета.
/// </summary>
public sealed record InventoryItemCreateParameters(
	InventoryId InventoryId,
	InventoryItemDefinitionId DefinitionId,
	long Quantity,
	InventoryOperationContext OperationContext);
