using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;

/// <summary>
/// Параметри оновлення предмета без зміни його кількості та визначення.
/// </summary>
public sealed record InventoryItemUpdateParameters(
	InventoryItem Item,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
