using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Remove;

/// <summary>
/// Параметри видалення tattoo-предмета з appearance-інвентаря персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooRemoveParameters(
	ItemInstanceId CharacterId,
	ItemInstanceId ItemInstanceId,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
