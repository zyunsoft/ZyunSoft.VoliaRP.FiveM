using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Data;

/// <summary>
/// Типи предметів зовнішності персонажа.
/// </summary>
public static class CharacterAppearanceItemTypes
{
	public static readonly InventoryItemType Appearance = new(2);

	public static readonly InventoryItemType Hair = new(3);

	public static readonly InventoryItemType Beard = new(4);

	public static readonly InventoryItemType Eyebrow = new(5);

	public static readonly InventoryItemType Tattoo = new(7);

	public static readonly InventoryItemType Makeup = new(8);

	public static readonly InventoryItemType Blush = new(9);

	public static readonly InventoryItemType Lipstick = new(10);
}
