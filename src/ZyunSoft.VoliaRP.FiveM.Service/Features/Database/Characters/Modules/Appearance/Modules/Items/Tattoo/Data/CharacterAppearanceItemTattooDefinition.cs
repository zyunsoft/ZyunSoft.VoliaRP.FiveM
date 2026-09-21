using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;

/// <summary>
/// Типізовані незмінні дані визначення tattoo як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemTattooDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	string Name,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemTattooZoneId Zone,
	CharacterAppearanceItemIndex OverlayId
) : CharacterAppearanceItemDefinition(Name);
