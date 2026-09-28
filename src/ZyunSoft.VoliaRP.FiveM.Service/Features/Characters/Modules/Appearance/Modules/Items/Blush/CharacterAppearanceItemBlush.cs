using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush;

/// <summary>
/// Агрегат blush-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBlush
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemBlush>
{
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.Appearance.ItemTypes.Blush);

	internal CharacterAppearanceItemBlush(
		InventoryItem item,
		CharacterAppearanceItemBlushDefinition definition,
		CharacterAppearanceItemBlushInstance instance) : base(item)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
		EnsureTypedIdentity(definition.ItemDefinitionId, instance.ItemInstanceId, ItemType);
	}

	internal CharacterAppearanceItemBlushDefinition Definition { get; }

	internal CharacterAppearanceItemBlushInstance Instance { get; }

	protected override CharacterAppearanceItem WithItem(InventoryItem item)
	{
		return new CharacterAppearanceItemBlush(item, Definition, Instance);
	}

	internal override object GetHistorySnapshot()
	{
		return CharacterAppearanceItemBlushModel.FromDomain(this);
	}

	public static CharacterAppearanceItemBlush CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemBlush(
			inventoryItem,
			new CharacterAppearanceItemBlushDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode(CharacterAppearanceItemCollectionCodes.Base),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemBlushInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
