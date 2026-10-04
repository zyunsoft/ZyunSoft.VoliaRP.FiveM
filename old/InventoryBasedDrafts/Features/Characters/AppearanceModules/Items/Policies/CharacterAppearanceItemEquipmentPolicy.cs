using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies;

/// <summary>
/// Визначає правила зберігання та екіпірування предметів зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemEquipmentPolicy
{
	internal InventoryAddress GetStorageAddress(InventoryItemId characterId)
	{
		return GetAddress(characterId, InventoryCodeValues.CharacterInventories.AppearanceStorage);
	}

	internal (InventoryAddress Inventory, InventorySlot? Slot) GetEquipmentAddress(
		InventoryItemId characterId,
		InventoryItemType itemType)
	{
		if (itemType.Value == InventoryCodeValues.Items.CharacterAppearance.Tattoo)
		{
			return (GetAddress(characterId, InventoryCodeValues.CharacterInventories.Tattoos), null);
		}

		int slot = itemType.Value switch
		{
			InventoryCodeValues.Items.CharacterAppearance.Hair => InventoryCodeValues.CharacterInventories.AppearanceSlots.Hair,
			InventoryCodeValues.Items.CharacterAppearance.Beard => InventoryCodeValues.CharacterInventories.AppearanceSlots.Beard,
			InventoryCodeValues.Items.CharacterAppearance.Eyebrow => InventoryCodeValues.CharacterInventories.AppearanceSlots.Eyebrow,
			InventoryCodeValues.Items.CharacterAppearance.Makeup => InventoryCodeValues.CharacterInventories.AppearanceSlots.Makeup,
			InventoryCodeValues.Items.CharacterAppearance.Blush => InventoryCodeValues.CharacterInventories.AppearanceSlots.Blush,
			InventoryCodeValues.Items.CharacterAppearance.Lipstick => InventoryCodeValues.CharacterInventories.AppearanceSlots.Lipstick,
			_ => throw new CharacterAppearanceItemDataTypeInvalidException()
		};

		return (
			GetAddress(characterId, InventoryCodeValues.CharacterInventories.Appearance),
			new InventorySlot(slot));
	}

	internal void EnsureInStorage(
		InventoryItemPlacement placement,
		InventoryItemId characterId)
	{
		if (placement.Inventory != GetStorageAddress(characterId))
		{
			throw new CharacterAppearanceItemInventoryLocationInvalidException();
		}
	}

	internal void EnsureTattooEquippedOnCharacter(
		InventoryItemPlacement placement,
		InventoryItemId characterId)
	{
		if (placement.ItemType.Value != InventoryCodeValues.Items.CharacterAppearance.Tattoo)
		{
			throw new CharacterAppearanceItemInventoryLocationInvalidException();
		}

		(InventoryAddress inventory, InventorySlot? slot) = GetEquipmentAddress(characterId, placement.ItemType);
		if (placement.Inventory != inventory || placement.Slot != slot)
		{
			throw new CharacterAppearanceItemInventoryLocationInvalidException();
		}
	}

	private static InventoryAddress GetAddress(InventoryItemId characterId, int inventoryType)
	{
		if (characterId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		return new InventoryAddress(
			new InventoryOwnerType(InventoryCodeValues.Owners.Character),
			characterId.Value,
			new InventoryType(inventoryType));
	}
}
