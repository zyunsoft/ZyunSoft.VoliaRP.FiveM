using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair;

/// <summary>
/// Агрегат hair-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemHair
{
	internal CharacterAppearanceItemHair(
		CharacterAppearanceItemHairDefinition definition,
		CharacterAppearanceItemHairInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemHairDefinition Definition { get; }

	internal CharacterAppearanceItemHairInstance Instance { get; }

	public InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public ItemInstanceId InstanceId => Instance.ItemInstanceId;
}
