using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush.Data;

/// <summary>
/// Типізовані незмінні дані визначення blush як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemBlushDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
);
