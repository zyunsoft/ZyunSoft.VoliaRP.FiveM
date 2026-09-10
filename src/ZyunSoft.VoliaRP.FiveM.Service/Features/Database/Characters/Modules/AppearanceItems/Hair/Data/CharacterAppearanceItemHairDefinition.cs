using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair.Data;

/// <summary>
/// Типізовані незмінні дані визначення hair як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemHairDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex DrawableId,
	CharacterAppearanceItemIndex TextureId
);
