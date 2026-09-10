using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard;

/// <summary>
/// Агрегат beard-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBeard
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

	public InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public ItemInstanceId InstanceId => Instance.ItemInstanceId;
}
