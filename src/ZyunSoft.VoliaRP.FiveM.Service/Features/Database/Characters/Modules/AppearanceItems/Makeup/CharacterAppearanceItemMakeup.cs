using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup;

/// <summary>
/// Агрегат makeup-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemMakeup
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemMakeup>
{
	internal CharacterAppearanceItemMakeup(
		CharacterAppearanceItemMakeupDefinition definition,
		CharacterAppearanceItemMakeupInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemMakeupDefinition Definition { get; }

	internal CharacterAppearanceItemMakeupInstance Instance { get; }

	public override InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public override ItemInstanceId InstanceId => Instance.ItemInstanceId;

	public static CharacterAppearanceItemMakeup CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemMakeup(
			new CharacterAppearanceItemMakeupDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode("base"),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemMakeupInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
