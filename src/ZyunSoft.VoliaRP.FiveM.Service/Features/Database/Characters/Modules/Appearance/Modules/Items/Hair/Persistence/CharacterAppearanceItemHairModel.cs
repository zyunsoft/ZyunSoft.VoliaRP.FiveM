using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Persistence;

/// <summary>
/// Рядок typed-таблиць hair-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemHairModel
{
	public required long ItemDefinitionId { get; init; }
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int DrawableId { get; init; }
	public required int TextureId { get; init; }
	public required long ItemInstanceId { get; init; }
	public required short PrimaryColor { get; init; }
	public required short HighlightColor { get; init; }

	internal CharacterAppearanceItemHair ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemHair(
			new CharacterAppearanceItemHairDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemIndex(DrawableId),
				new CharacterAppearanceItemIndex(TextureId)),
			new CharacterAppearanceItemHairInstance(
				new ItemInstanceId(ItemInstanceId),
				new CharacterAppearanceHairColor(PrimaryColor),
				new CharacterAppearanceHairColor(HighlightColor)));
	}
}
