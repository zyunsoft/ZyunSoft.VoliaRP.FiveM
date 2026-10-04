using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Overlay;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;

/// <summary>
/// Предмет зовнішності з параметрами, потрібними для застосування в GTA.
/// </summary>
public sealed class CharacterAppearanceItem : InventoryItem
{
	private CharacterAppearanceItem(
		InventoryItemId id,
		InventoryItemType type,
		CharacterAppearanceItemData data)
		: base(id, type)
	{
		ArgumentNullException.ThrowIfNull(data);
		if (!IsCompatible(type, data))
		{
			throw new CharacterAppearanceItemDataTypeInvalidException();
		}

		Data = data;
	}

	/// <summary>
	/// Дані конкретного предмета зовнішності.
	/// </summary>
	public CharacterAppearanceItemData Data { get; }

	/// <summary>
	/// Створює предмет зовнішності з перевіркою відповідності його типу та даних.
	/// </summary>
	public static CharacterAppearanceItem Create(
		InventoryItemId id,
		InventoryItemType type,
		CharacterAppearanceItemData data)
	{
		return new CharacterAppearanceItem(id, type, data);
	}

	internal static bool IsCompatible(
		InventoryItemType type,
		CharacterAppearanceItemData data)
	{
		if (type.Value == InventoryCodeValues.Items.CharacterAppearance.Hair)
		{
			return data is CharacterAppearanceHairItemData;
		}

		if (type.Value is InventoryCodeValues.Items.CharacterAppearance.Eyebrow
			or InventoryCodeValues.Items.CharacterAppearance.Beard
			or InventoryCodeValues.Items.CharacterAppearance.Makeup
			or InventoryCodeValues.Items.CharacterAppearance.Blush
			or InventoryCodeValues.Items.CharacterAppearance.Lipstick)
		{
			return data is CharacterAppearanceOverlayItemData;
		}

		return type.Value == InventoryCodeValues.Items.CharacterAppearance.Tattoo
			&& data is CharacterAppearanceTattooItemData;
	}
}
