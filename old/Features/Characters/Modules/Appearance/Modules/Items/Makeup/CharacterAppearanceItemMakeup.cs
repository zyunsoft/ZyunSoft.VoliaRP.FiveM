using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup;

/// <summary>
/// Агрегат makeup-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemMakeup
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemMakeup>
{
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.Appearance.ItemTypes.Makeup);

	internal CharacterAppearanceItemMakeup(
		InventoryItem item,
		CharacterAppearanceItemMakeupDefinition definition,
		CharacterAppearanceItemMakeupInstance instance) : base(item)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
		EnsureTypedIdentity(definition.ItemDefinitionId, instance.ItemInstanceId, ItemType);
	}

	internal CharacterAppearanceItemMakeupDefinition Definition { get; }

	internal CharacterAppearanceItemMakeupInstance Instance { get; }

	protected override CharacterAppearanceItem WithItem(InventoryItem item)
	{
		return new CharacterAppearanceItemMakeup(item, Definition, Instance);
	}

	internal override object GetHistorySnapshot()
	{
		return CharacterAppearanceItemMakeupModel.FromDomain(this);
	}

	public static CharacterAppearanceItemMakeup CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemMakeup(
			inventoryItem,
			new CharacterAppearanceItemMakeupDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode(CharacterAppearanceItemCollectionCodes.Base),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemMakeupInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
