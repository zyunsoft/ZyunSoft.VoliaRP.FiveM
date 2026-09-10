using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Get;

/// <summary>
/// Параметри завантаження appearance-предметів із можливістю створити відсутні дефолтні предмети.
/// </summary>
public sealed record CharacterAppearanceItemsGetParameters(
	InventoryId AppearanceInventoryId,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId);
