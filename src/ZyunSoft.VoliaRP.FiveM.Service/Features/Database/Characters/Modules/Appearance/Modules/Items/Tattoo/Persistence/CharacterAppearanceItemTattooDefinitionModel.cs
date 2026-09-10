using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Persistence;

internal sealed class CharacterAppearanceItemTattooDefinitionModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required short Zone { get; init; }
	public required int OverlayId { get; init; }

	internal CharacterAppearanceItemTattooDefinition ToDomain()
	{
		return new CharacterAppearanceItemTattooDefinition(
			new InventoryItemDefinitionId(ItemDefinitionId),
			Name,
			new CharacterAppearanceItemCollectionCode(CollectionCode),
			new CharacterAppearanceItemTattooZoneId(Zone),
			new CharacterAppearanceItemIndex(OverlayId));
	}
}
