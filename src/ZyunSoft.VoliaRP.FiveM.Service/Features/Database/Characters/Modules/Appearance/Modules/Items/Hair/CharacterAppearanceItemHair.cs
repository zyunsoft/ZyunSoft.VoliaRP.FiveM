using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;

/// <summary>
/// Агрегат hair-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemHair
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemHair>
{
	internal CharacterAppearanceItemHair(
		CharacterAppearanceItemHairDefinition definition,
		CharacterAppearanceItemHairInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemHairDefinition Definition { get; }

	internal CharacterAppearanceItemHairInstance Instance { get; }

	public override InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public override ItemInstanceId InstanceId => Instance.ItemInstanceId;

	public static CharacterAppearanceItemHair CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemHair(
			new CharacterAppearanceItemHairDefinition(
				inventoryItem.Data.Definition.Id,
				inventoryItem.Data.Definition.Code,
				new CharacterAppearanceItemCollectionCode("base"),
				new CharacterAppearanceItemIndex(0),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemHairInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				new CharacterAppearanceHairColor(0)));
	}
}
