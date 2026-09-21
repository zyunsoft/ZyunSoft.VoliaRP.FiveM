using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;

/// <summary>
/// Типізовані незмінні дані визначення eyebrow як предмета appearance-інвентаря.
/// </summary>
public sealed record CharacterAppearanceItemEyebrowDefinition(
	InventoryItemDefinitionId ItemDefinitionId,
	string Name,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemIndex StyleId
) : CharacterAppearanceItemDefinition(Name);
