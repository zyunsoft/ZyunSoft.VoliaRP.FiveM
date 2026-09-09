using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Increase;

/// <summary>
/// Параметри збільшення кількості екземпляра предмета.
/// </summary>
public sealed record InventoryIncreaseItemQuantityParameters(
	Inventory Inventory,
	InventoryItem Item,
	int Quantity,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	InventoryOperationHistoryMode HistoryMode);
