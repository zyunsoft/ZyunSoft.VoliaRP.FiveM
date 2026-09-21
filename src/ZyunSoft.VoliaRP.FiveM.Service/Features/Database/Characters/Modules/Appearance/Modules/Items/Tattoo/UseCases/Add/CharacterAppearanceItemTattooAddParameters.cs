using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Add;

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
