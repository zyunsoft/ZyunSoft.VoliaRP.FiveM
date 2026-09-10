using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup.Data;

/// <summary>
/// Типізовані незмінні дані визначення makeup як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemMakeupDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
);
