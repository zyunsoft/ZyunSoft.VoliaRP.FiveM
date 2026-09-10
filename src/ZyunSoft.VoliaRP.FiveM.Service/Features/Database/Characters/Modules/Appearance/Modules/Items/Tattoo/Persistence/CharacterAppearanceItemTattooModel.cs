using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Persistence;

/// <summary>
/// Рядок typed-таблиць tattoo-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemTattooModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required short Zone { get; init; }
	public required int OverlayId { get; init; }
	public required long ItemInstanceId { get; init; }
	public required short ColorId { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemTattoo ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemTattoo(
			new CharacterAppearanceItemTattooDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemTattooZoneId(Zone),
				new CharacterAppearanceItemIndex(OverlayId)),
			new CharacterAppearanceItemTattooInstance(
				new ItemInstanceId(ItemInstanceId),
				new CharacterAppearanceHairColor(ColorId),
				new CharacterAppearanceFactor(Opacity)));
	}
}
