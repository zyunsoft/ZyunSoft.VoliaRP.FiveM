using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo;

/// <summary>
/// Агрегат tattoo-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattoo : CharacterAppearanceItem
{
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.Appearance.ItemTypes.Tattoo);

	internal CharacterAppearanceItemTattoo(
		InventoryItem item,
		CharacterAppearanceItemTattooDefinition definition,
		CharacterAppearanceItemTattooInstance instance) : base(item)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
		EnsureTypedIdentity(definition.ItemDefinitionId, instance.ItemInstanceId, ItemType);
	}

	internal CharacterAppearanceItemTattooDefinition Definition { get; }

	internal CharacterAppearanceItemTattooInstance Instance { get; }

	protected override CharacterAppearanceItem WithItem(InventoryItem item)
	{
		return new CharacterAppearanceItemTattoo(item, Definition, Instance);
	}

	internal override object GetHistorySnapshot()
	{
		return CharacterAppearanceItemTattooModel.FromDomain(this);
	}
}
