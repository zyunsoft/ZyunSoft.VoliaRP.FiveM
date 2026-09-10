using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Change;

/// <summary>
/// Параметри зміни кількості предмета.
/// Додатне значення збільшує кількість, від'ємне — зменшує.
/// </summary>
public sealed record InventoryItemQuantityChangeParameters(
	Inventory Inventory,
	InventoryItem Item,
	bool CheckOwnership,
	int QuantityDelta,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
