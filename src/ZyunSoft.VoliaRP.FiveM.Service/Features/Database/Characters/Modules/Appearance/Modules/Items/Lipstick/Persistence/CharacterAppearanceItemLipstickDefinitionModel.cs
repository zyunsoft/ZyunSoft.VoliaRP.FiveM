using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Persistence;

internal sealed class CharacterAppearanceItemLipstickDefinitionModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }

	internal CharacterAppearanceItemLipstickDefinition ToDomain()
	{
		return new CharacterAppearanceItemLipstickDefinition(
			new InventoryItemDefinitionId(ItemDefinitionId),
			Name,
			new CharacterAppearanceItemCollectionCode(CollectionCode),
			new CharacterAppearanceItemIndex(StyleId));
	}
}
