using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data.Definition;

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
