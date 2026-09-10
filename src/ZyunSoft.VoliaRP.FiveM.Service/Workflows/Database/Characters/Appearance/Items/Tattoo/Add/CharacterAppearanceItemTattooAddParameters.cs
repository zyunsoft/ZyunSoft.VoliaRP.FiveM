using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Add;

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
