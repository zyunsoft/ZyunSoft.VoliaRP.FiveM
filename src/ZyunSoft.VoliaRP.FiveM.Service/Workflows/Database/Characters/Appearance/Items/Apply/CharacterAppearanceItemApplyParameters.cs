using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Параметри зміни предмета зовнішності персонажа.
/// </summary>
public sealed record CharacterAppearanceItemApplyParameters(
	ItemInstanceId CharacterId,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
