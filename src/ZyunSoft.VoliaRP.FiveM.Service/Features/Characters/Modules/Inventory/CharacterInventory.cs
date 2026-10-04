using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Owners;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

using InventoryBase = ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventory;

/// <summary>
/// Єдиний інвентар персонажа: слот активного комплекту та десять кишень.
/// Розміщення предметів зберігає ядро інвентаря.
/// </summary>
/// <remarks>
/// Створює єдиний інвентар персонажа з фіксованими слотами.
/// </remarks>
public sealed class CharacterInventory(UserId userId, CharacterSlot characterSlot) : InventoryBase(CreateAddress(userId, characterSlot), slotDefinitions)
{
	private const int InventoryTypeCode = 1;
	private static readonly InventorySlot outfitSlot = new(1);
	private static readonly InventorySlot[] pocketSlots =
	[
		new(2),
		new(3),
		new(4),
		new(5),
		new(6),
		new(7),
		new(8),
		new(9),
		new(10),
		new(11)
	];
	private static readonly IReadOnlyList<InventorySlot> readOnlyPocketSlots = Array.AsReadOnly(pocketSlots);
	private static readonly InventorySlotDefinition[] slotDefinitions =
	[
		new(outfitSlot, OutfitItemType.Value),
		.. pocketSlots.Select(static slot => new InventorySlotDefinition(slot))
	];

	/// <summary>
	/// Тип власника інвентаря персонажа.
	/// </summary>
	public static InventoryOwnerType OwnerType { get; } = new(InventoryCodeValues.OwnerTypes.Character);

	/// <summary>
	/// Тип єдиного інвентаря персонажа.
	/// </summary>
	public static InventoryType InventoryType { get; } = new(InventoryTypeCode);

	/// <summary>
	/// Повертає слот, у якому персонаж носить активний комплект одягу.
	/// </summary>
	public InventorySlot GetOutfitSlot()
	{
		return outfitSlot;
	}

	/// <summary>
	/// Повертає слоти кишень персонажа.
	/// </summary>
	public IReadOnlyList<InventorySlot> GetPocketSlots()
	{
		return readOnlyPocketSlots;
	}

	/// <summary>
	/// Повертає першу вільну кишеню або помилку, якщо всі кишені зайняті.
	/// </summary>
	public InventorySlot GetFreePocketSlot()
	{
		foreach (InventorySlot pocketSlot in pocketSlots)
		{
			if (Items.All(item => item.Slot != pocketSlot))
			{
				return pocketSlot;
			}
		}

		throw new InventoryFullException();
	}

	private static InventoryAddress CreateAddress(UserId userId, CharacterSlot characterSlot)
	{
		ArgumentNullException.ThrowIfNull(userId);
		ArgumentNullException.ThrowIfNull(characterSlot);

		return new InventoryAddress(
			OwnerType,
			InventoryEntityKey.FromComposite(userId.Value, characterSlot.Value),
			InventoryType);
	}
}
