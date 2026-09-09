using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Decrease;

/// <summary>
/// Параметри зменшення кількості екземпляра предмета в інвентарі.
/// </summary>
public sealed record InventoryDecreaseItemQuantityParameters(
	Inventory Inventory,
	InventoryItem Item,
	int Quantity,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	InventoryOperationHistoryMode HistoryMode);
