using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard.Data;

/// <summary>
/// Типізовані незмінні дані визначення beard як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemBeardDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
);
