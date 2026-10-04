using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard;

/// <summary>
/// Агрегат beard-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBeard
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemBeard>
{
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.Appearance.ItemTypes.Beard);

	internal CharacterAppearanceItemBeard(
		InventoryItem item,
		CharacterAppearanceItemBeardDefinition definition,
		CharacterAppearanceItemBeardInstance instance) : base(item)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
		EnsureTypedIdentity(definition.ItemDefinitionId, instance.ItemInstanceId, ItemType);
	}

	internal CharacterAppearanceItemBeardDefinition Definition { get; }

	internal CharacterAppearanceItemBeardInstance Instance { get; }

	protected override CharacterAppearanceItem WithItem(InventoryItem item)
	{
		return new CharacterAppearanceItemBeard(item, Definition, Instance);
	}

	internal override object GetHistorySnapshot()
	{
		return CharacterAppearanceItemBeardModel.FromDomain(this);
	}

	public static CharacterAppearanceItemBeard CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemBeard(
			inventoryItem,
			new CharacterAppearanceItemBeardDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode(CharacterAppearanceItemCollectionCodes.Base),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemBeardInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
