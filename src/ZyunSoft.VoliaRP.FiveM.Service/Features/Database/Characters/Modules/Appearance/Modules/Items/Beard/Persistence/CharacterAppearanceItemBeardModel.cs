using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Persistence;

/// <summary>
/// Рядок typed-таблиць beard-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemBeardModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }
	public required long ItemInstanceId { get; init; }
	public required short ColorId { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemBeard ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemBeard(
			new CharacterAppearanceItemBeardDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemBeardInstance(
				new ItemInstanceId(ItemInstanceId),
				new CharacterAppearanceHairColor(ColorId),
				new CharacterAppearanceFactor(Opacity)));
	}
}
