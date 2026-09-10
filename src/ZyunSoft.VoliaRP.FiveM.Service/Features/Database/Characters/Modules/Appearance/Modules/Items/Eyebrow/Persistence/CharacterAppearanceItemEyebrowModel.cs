using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Persistence;

/// <summary>
/// Рядок typed-таблиць eyebrow-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemEyebrowModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }
	public required long ItemInstanceId { get; init; }
	public required short ColorId { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemEyebrow ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemEyebrow(
			new CharacterAppearanceItemEyebrowDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemEyebrowInstance(
				new ItemInstanceId(ItemInstanceId),
				new CharacterAppearanceHairColor(ColorId),
				new CharacterAppearanceFactor(Opacity)));
	}
}
