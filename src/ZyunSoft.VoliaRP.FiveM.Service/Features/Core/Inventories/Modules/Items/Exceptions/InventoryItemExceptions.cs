using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

/// <summary>
/// Базовий доменний виняток модуля предметів інвентаря.
/// </summary>
public abstract class InventoryItemException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: InventoryException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(InventoryItemException))
{
}

/// <summary>
/// Ідентифікатор предмета має бути більшим за нуль.
/// </summary>
public sealed class InventoryItemIdInvalidException()
	: InventoryItemException(
		"inventory_item_id_invalid",
		"InventoryItemIdInvalid",
		"Ідентифікатор предмета має бути більшим за нуль.")
{
}

/// <summary>
/// Предмет не має поточного розміщення в інвентарі.
/// </summary>
public sealed class InventoryItemNotPlacedException()
	: InventoryItemException(
		"inventory_item_not_placed",
		"InventoryItemNotPlaced",
		"Предмет не розміщено в жодному інвентарі.")
{
}

/// <summary>
/// Предмет не перебуває у очікуваному вихідному інвентарі.
/// </summary>
public sealed class InventoryItemSourceMismatchException()
	: InventoryItemException(
		"inventory_item_source_mismatch",
		"InventoryItemSourceMismatch",
		"Предмет не перебуває у вихідному інвентарі для цієї операції.",
		409)
{
}

/// <summary>Предмет уже міститься в цьому агрегаті інвентаря.</summary>
public sealed class InventoryItemAlreadyInInventoryException()
	: InventoryItemException(
		"inventory_item_already_in_inventory",
		"InventoryItemAlreadyInInventory",
		"Предмет уже міститься в цьому інвентарі.")
{
}

/// <summary>Позиція предмета не відповідає адресі цього інвентаря.</summary>
public sealed class InventoryItemAddressMismatchException()
	: InventoryItemException(
		"inventory_item_address_mismatch",
		"InventoryItemAddressMismatch",
		"Позиція предмета не відповідає адресі цього інвентаря.",
		500)
{
}

/// <summary>
/// Два предмети не можна поміняти місцями, якщо вони не займають різні слоти одного інвентаря.
/// </summary>
public sealed class InventoryItemsCannotBeSwappedException()
	: InventoryItemException(
		"inventory_items_cannot_be_swapped",
		"InventoryItemsCannotBeSwapped",
		"Предмети можна міняти місцями лише між різними слотами одного інвентаря.")
{
}

/// <summary>
/// Предмет не можна перемістити у власний вкладений інвентар.
/// </summary>
public sealed class InventoryItemContainerCycleException()
	: InventoryItemException(
		"inventory_item_container_cycle",
		"InventoryItemContainerCycle",
		"Предмет не можна перемістити у власний вкладений інвентар.")
{
}

/// <summary>
/// Ключ інвентаря предмета-контейнера має бути додатним числовим ідентифікатором.
/// </summary>
public sealed class InventoryItemContainerOwnerKeyInvalidException()
	: InventoryItemException(
		"inventory_item_container_owner_key_invalid",
		"InventoryItemContainerOwnerKeyInvalid",
		"Ключ власника інвентаря предмета має бути додатним числовим ідентифікатором.")
{
}

/// <summary>
/// Предмет-контейнер не знайдено.
/// </summary>
public sealed class InventoryItemContainerNotFoundException()
	: InventoryItemException(
		"inventory_item_container_not_found",
		"InventoryItemContainerNotFound",
		"Предмет-контейнер для цього інвентаря не знайдено.",
		404)
{
}

/// <summary>
/// Вкладений інвентар предмета-контейнера не створено.
/// </summary>
public sealed class InventoryItemContainerInventoryNotFoundException()
	: InventoryItemException(
		"inventory_item_container_inventory_not_found",
		"InventoryItemContainerInventoryNotFound",
		"Вкладений інвентар предмета-контейнера не створено.",
		404)
{
}

/// <summary>
/// Слот інвентаря вже зайнятий.
/// </summary>
public sealed class InventorySlotOccupiedException()
	: InventoryItemException(
		"inventory_slot_occupied",
		"InventorySlotOccupied",
		"Вказаний слот інвентаря вже зайнятий.")
{
}
