using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush;

/// <summary>
/// Агрегат blush-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBlush
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemBlush>
{
	internal CharacterAppearanceItemBlush(
		CharacterAppearanceItemBlushDefinition definition,
		CharacterAppearanceItemBlushInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemBlushDefinition Definition { get; }

	internal CharacterAppearanceItemBlushInstance Instance { get; }

	public override InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public override ItemInstanceId InstanceId => Instance.ItemInstanceId;

	public static CharacterAppearanceItemBlush CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemBlush(
			new CharacterAppearanceItemBlushDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode("base"),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemBlushInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
