using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Data;

internal sealed class CharacterAppearanceItemMakeupDefinitionModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }

	internal CharacterAppearanceItemMakeupDefinition ToDomain()
	{
		return new CharacterAppearanceItemMakeupDefinition(
			new InventoryItemDefinitionId(ItemDefinitionId),
			Name,
			new CharacterAppearanceItemCollectionCode(CollectionCode),
			new CharacterAppearanceItemIndex(StyleId));
	}
}
