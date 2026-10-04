using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair;

/// <summary>
/// Агрегат hair-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemHair
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemHair>
{
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.Appearance.ItemTypes.Hair);

	internal CharacterAppearanceItemHair(
		InventoryItem item,
		CharacterAppearanceItemHairDefinition definition,
		CharacterAppearanceItemHairInstance instance) : base(item)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
		EnsureTypedIdentity(definition.ItemDefinitionId, instance.ItemInstanceId, ItemType);
	}

	internal CharacterAppearanceItemHairDefinition Definition { get; }

	internal CharacterAppearanceItemHairInstance Instance { get; }

	protected override CharacterAppearanceItem WithItem(InventoryItem item)
	{
		return new CharacterAppearanceItemHair(item, Definition, Instance);
	}

	internal override object GetHistorySnapshot()
	{
		return CharacterAppearanceItemHairModel.FromDomain(this);
	}

	public static CharacterAppearanceItemHair CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemHair(
			inventoryItem,
			new CharacterAppearanceItemHairDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode(CharacterAppearanceItemCollectionCodes.Base),
				new CharacterAppearanceItemIndex(0),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemHairInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				new CharacterAppearanceHairColor(0)));
	}
}
