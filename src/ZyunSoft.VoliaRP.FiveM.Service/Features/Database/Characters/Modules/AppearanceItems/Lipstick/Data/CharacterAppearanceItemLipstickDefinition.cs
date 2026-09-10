using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick.Data;

/// <summary>
/// Типізовані незмінні дані визначення lipstick як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemLipstickDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
);
