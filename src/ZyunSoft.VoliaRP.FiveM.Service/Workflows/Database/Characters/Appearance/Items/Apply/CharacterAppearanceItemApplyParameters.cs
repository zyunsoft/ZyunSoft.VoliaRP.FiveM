using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Контекст створення предмета зовнішності, якщо його ще немає в appearance-інвентарі.
/// </summary>
public sealed record CharacterAppearanceItemApplyParameters(
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId,
	bool SaveHistory);
