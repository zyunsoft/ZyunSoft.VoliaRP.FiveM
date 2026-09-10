using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Data;

/// <summary>
/// Типізовані незмінні дані визначення lipstick як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemLipstickDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	string Name,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
) : CharacterAppearanceItemDefinition(Name);
