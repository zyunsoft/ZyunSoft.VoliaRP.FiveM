using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow;

/// <summary>
/// Агрегат eyebrow-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemEyebrow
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

	public InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public ItemInstanceId InstanceId => Instance.ItemInstanceId;
}
