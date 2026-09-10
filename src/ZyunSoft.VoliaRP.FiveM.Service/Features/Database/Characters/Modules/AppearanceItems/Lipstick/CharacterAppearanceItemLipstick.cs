using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick;

/// <summary>
/// Агрегат lipstick-предмета зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemLipstick
{
	internal CharacterAppearanceItemLipstick(
		CharacterAppearanceItemLipstickDefinition definition,
		CharacterAppearanceItemLipstickInstance instance)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(instance);

		Definition = definition;
		Instance = instance;
	}

	internal CharacterAppearanceItemLipstickDefinition Definition { get; }

	internal CharacterAppearanceItemLipstickInstance Instance { get; }

	public InventoryItemDefinitionId DefinitionId => Definition.ItemDefinitionId;

	public ItemInstanceId InstanceId => Instance.ItemInstanceId;
}
