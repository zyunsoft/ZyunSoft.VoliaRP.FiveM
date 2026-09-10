using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Split;

/// <summary>
/// Параметри розділення стосу предмета на два стоси.
/// </summary>
public sealed record InventoryItemSplitParameters(
	Inventory Inventory,
	InventoryItem Item,
	int Quantity,
	bool CheckOwnership,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId);
