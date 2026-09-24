using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Add;

/// <summary>
/// Параметри додавання tattoo-предмета до appearance-інвентаря персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooAddParameters(
	ItemInstanceId CharacterId,
	CharacterAppearanceItems AppearanceItems,
	string DefinitionCode,
	CharacterAppearanceItemTattooDefinition Definition,
	CharacterAppearanceItemTattooInstance Instance,
	InventoryOperationContext OperationContext);
