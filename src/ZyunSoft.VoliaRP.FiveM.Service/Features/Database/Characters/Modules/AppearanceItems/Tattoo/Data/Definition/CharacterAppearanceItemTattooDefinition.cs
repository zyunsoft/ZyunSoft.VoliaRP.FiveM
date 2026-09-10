using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Data.Definition;

/// <summary>
/// Типізовані незмінні дані визначення tattoo як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemTattooDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemTattooZoneId Zone,
	CharacterAppearanceItemIndex OverlayId
);
