using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard;

/// <summary>
/// Агрегат beard-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBeard
	: CharacterAppearanceItem, ICharacterAppearanceItem<CharacterAppearanceItemBeard>
{
	internal CharacterAppearanceItemBeard(
		CharacterAppearanceItemBeardDefinition definition,
		CharacterAppearanceItemBeardInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemBeardDefinition Definition { get; }

	internal CharacterAppearanceItemBeardInstance Instance { get; }

	public override InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public override ItemInstanceId InstanceId => Instance.ItemInstanceId;

	public static CharacterAppearanceItemBeard CreateDefault(InventoryItem inventoryItem)
	{
		ArgumentNullException.ThrowIfNull(inventoryItem);

		return new CharacterAppearanceItemBeard(
			new CharacterAppearanceItemBeardDefinition(
				inventoryItem.Data.Definition.Id,
				new CharacterAppearanceItemCollectionCode("base"),
				new CharacterAppearanceItemIndex(0)),
			new CharacterAppearanceItemBeardInstance(
				inventoryItem.Id,
				new CharacterAppearanceHairColor(0),
				CharacterAppearanceFactor.Zero));
	}
}
