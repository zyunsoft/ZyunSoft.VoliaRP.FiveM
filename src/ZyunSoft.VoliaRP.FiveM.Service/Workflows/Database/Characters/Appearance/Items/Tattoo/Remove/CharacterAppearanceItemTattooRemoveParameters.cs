using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Remove;

/// <summary>
/// Параметри видалення tattoo-предмета з appearance-інвентаря персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooRemoveParameters(
	ItemInstanceId CharacterId,
	ItemInstanceId ItemInstanceId,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
