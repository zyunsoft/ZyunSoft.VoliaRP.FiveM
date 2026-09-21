using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Базовий агрегат одиночного appearance-предмета персонажа.
/// </summary>
public abstract class CharacterAppearanceItem
{
	public abstract InventoryItemDefinitionId DefinitionId { get; }

	public abstract ItemInstanceId InstanceId { get; }
}

/// <summary>
/// Контракт одиночного appearance-предмета, який має стандартний стан.
/// </summary>
public interface ICharacterAppearanceItem<TItem>
	where TItem : CharacterAppearanceItem, ICharacterAppearanceItem<TItem>
{
	static abstract TItem CreateDefault(InventoryItem inventoryItem);
}
