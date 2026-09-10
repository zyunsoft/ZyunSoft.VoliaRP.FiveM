using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush.Persistence;

internal sealed class CharacterAppearanceItemBlushDefinitionModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }

	internal CharacterAppearanceItemBlushDefinition ToDomain()
	{
		return new CharacterAppearanceItemBlushDefinition(
			new InventoryItemDefinitionId(ItemDefinitionId),
			Name,
			new CharacterAppearanceItemCollectionCode(CollectionCode),
			new CharacterAppearanceItemIndex(StyleId));
	}
}
