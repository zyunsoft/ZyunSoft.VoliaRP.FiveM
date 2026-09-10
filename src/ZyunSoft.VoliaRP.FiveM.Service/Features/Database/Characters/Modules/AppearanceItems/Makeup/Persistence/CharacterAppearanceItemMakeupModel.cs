using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup.Persistence;

/// <summary>
/// Рядок typed-таблиць makeup-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemMakeupModel
{
	public required long ItemDefinitionId { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }
	public required long ItemInstanceId { get; init; }
	public required short ColorId { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemMakeup ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemMakeup(
			new CharacterAppearanceItemMakeupDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemMakeupInstance(
				new ItemInstanceId(ItemInstanceId),
				new CharacterAppearanceHairColor(ColorId),
				new CharacterAppearanceFactor(Opacity)));
	}
}
