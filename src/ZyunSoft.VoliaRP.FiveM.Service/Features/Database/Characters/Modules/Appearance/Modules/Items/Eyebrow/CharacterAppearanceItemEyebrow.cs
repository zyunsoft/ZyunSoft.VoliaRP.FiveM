using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow;

/// <summary>
/// Агрегат eyebrow-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemEyebrow
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemEyebrow>
{
	internal CharacterAppearanceItemEyebrow(
		CharacterAppearanceItemEyebrowDefinition definition,
		CharacterAppearanceItemEyebrowInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemEyebrowDefinition Definition { get; }

	internal CharacterAppearanceItemEyebrowInstance Instance { get; }

	public override InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public override ItemInstanceId InstanceId => Instance.ItemInstanceId;

	public static CharacterAppearanceItemEyebrow CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemEyebrow(
			new CharacterAppearanceItemEyebrowDefinition(
				inventoryItem.Data.Definition.Id,
				inventoryItem.Data.Definition.Code,
				new CharacterAppearanceItemCollectionCode("base"),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemEyebrowInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
