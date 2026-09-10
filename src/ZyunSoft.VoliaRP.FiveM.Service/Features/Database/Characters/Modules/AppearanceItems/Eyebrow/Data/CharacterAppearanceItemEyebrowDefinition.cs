using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow.Data;

/// <summary>
/// Типізовані незмінні дані визначення eyebrow як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemEyebrowDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
);
