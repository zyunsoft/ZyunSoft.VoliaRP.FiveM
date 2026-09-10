using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Persistence;

internal sealed class CharacterAppearanceItemEyebrowDefinitionModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }

	internal CharacterAppearanceItemEyebrowDefinition ToDomain()
	{
		return new CharacterAppearanceItemEyebrowDefinition(
			new InventoryItemDefinitionId(ItemDefinitionId),
			Name,
			new CharacterAppearanceItemCollectionCode(CollectionCode),
			new CharacterAppearanceItemIndex(StyleId));
	}
}
