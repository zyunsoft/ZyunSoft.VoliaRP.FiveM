using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup;

/// <summary>
/// Агрегат makeup-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemMakeup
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

	public InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public ItemInstanceId InstanceId => Instance.ItemInstanceId;
}
