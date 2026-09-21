using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;

/// <summary>
/// Типізовані незмінні дані визначення hair як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemHairDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	string Name,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex DrawableId,
	CharacterAppearanceItemIndex TextureId
) : CharacterAppearanceItemDefinition(Name);
