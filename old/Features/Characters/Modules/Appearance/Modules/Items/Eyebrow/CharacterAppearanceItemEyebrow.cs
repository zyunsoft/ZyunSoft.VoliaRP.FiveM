using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow;

/// <summary>
/// Агрегат eyebrow-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemEyebrow
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemEyebrow>
{
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.Appearance.ItemTypes.Eyebrow);

	internal CharacterAppearanceItemEyebrow(
		InventoryItem item,
		CharacterAppearanceItemEyebrowDefinition definition,
		CharacterAppearanceItemEyebrowInstance instance) : base(item)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
		EnsureTypedIdentity(definition.ItemDefinitionId, instance.ItemInstanceId, ItemType);
	}

	internal CharacterAppearanceItemEyebrowDefinition Definition { get; }

	internal CharacterAppearanceItemEyebrowInstance Instance { get; }

	protected override CharacterAppearanceItem WithItem(InventoryItem item)
	{
		return new CharacterAppearanceItemEyebrow(item, Definition, Instance);
	}

	internal override object GetHistorySnapshot()
	{
		return CharacterAppearanceItemEyebrowModel.FromDomain(this);
	}

	public static CharacterAppearanceItemEyebrow CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemEyebrow(
			inventoryItem,
			new CharacterAppearanceItemEyebrowDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode(CharacterAppearanceItemCollectionCodes.Base),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemEyebrowInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
