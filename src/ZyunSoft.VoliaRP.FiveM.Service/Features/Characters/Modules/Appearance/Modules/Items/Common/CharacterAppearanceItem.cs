using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Базовий предмет зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItem(InventoryItem item) : InventoryItem((item ?? throw new ArgumentNullException(nameof(item))).Id, item.Data)
{
	public InventoryItemDefinitionId DefinitionId => Data.Definition.Id;

	public ItemInstanceId InstanceId => Id;

	protected void EnsureTypedIdentity(
		InventoryItemDefinitionId definitionId,
		ItemInstanceId instanceId,
		InventoryItemType type)
	{
		if (definitionId != DefinitionId || instanceId != InstanceId || Data.Definition.Type != type)
		{
			throw new CharacterAppearanceItemValueInvalidException(nameof(instanceId));
		}
	}

	protected abstract CharacterAppearanceItem WithItem(InventoryItem item);

	internal abstract object GetHistorySnapshot();

	protected override InventoryItem WithData(InventoryItemData data)
	{
		return WithItem(new InventoryItem(Id, data));
	}
}

/// <summary>
/// Контракт предмета зовнішності, який має стандартний стан.
/// </summary>
public interface ICharacterAppearanceItem<TItem>
	where TItem : CharacterAppearanceItem, ICharacterAppearanceItem<TItem>
{
	static abstract TItem CreateDefault(InventoryItem inventoryItem);
}
