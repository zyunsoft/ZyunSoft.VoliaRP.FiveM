using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Restore;

/// <summary>
/// Параметри відновлення вилученого екземпляра предмета.
/// </summary>
public sealed record InventoryItemRestoreParameters(
	Inventory Inventory,
	InventoryItem Item,
	int Quantity,
	bool CheckOwnership,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
