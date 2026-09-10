using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer;

/// <summary>
/// Параметри перенесення частини кількості між існуючими предметами.
/// </summary>
public sealed record InventoryItemQuantityTransferParameters(
	Inventory SourceInventory,
	InventoryItem SourceItem,
	Inventory TargetInventory,
	InventoryItem TargetItem,
	bool CheckSourceOwnership,
	bool CheckTargetOwnership,
	int Quantity,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
