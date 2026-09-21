using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Remove;

/// <summary>
/// Параметри видалення tattoo-предмета з appearance-інвентаря персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooRemoveParameters(
	ItemInstanceId CharacterId,
	ItemInstanceId ItemInstanceId,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
