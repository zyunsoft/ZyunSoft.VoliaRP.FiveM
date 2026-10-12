using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

/// <summary>
/// Базовий доменний виняток фічі інвентарів.
/// </summary>
public abstract class InventoryException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: DomainException(code, messageKey, defaultMessage, statusCode, resourceType ?? typeof(InventoryException))
{
}

/// <summary>
/// Номер слота має бути більшим за нуль.
/// </summary>
public sealed class InventorySlotInvalidException()
	: InventoryException(
		"inventory_slot_invalid",
		"InventorySlotInvalid",
		"Номер слота інвентаря має бути більшим за нуль.")
{
}

/// <summary>
/// Слот недоступний у цьому інвентарі.
/// </summary>
public sealed class InventorySlotUnavailableException()
	: InventoryException(
		"inventory_slot_unavailable",
		"InventorySlotUnavailable",
		"Цей слот недоступний для інвентаря.")
{
}

/// <summary>
/// Слот уже зайнятий.
/// </summary>
public sealed class InventorySlotOccupiedException()
	: InventoryException(
		"inventory_slot_occupied",
		"InventorySlotOccupied",
		"Слот інвентаря вже зайнятий.")
{
}

/// <summary>
/// Немає вільного слота, сумісного з предметом.
/// </summary>
public sealed class InventoryFullException()
	: InventoryException(
		"inventory_full",
		"InventoryFull",
		"В інвентарі немає вільного слота для цього предмета.")
{
}

/// <summary>
/// Вага предмета або сума ваг виходить за підтримуваний діапазон.
/// </summary>
public sealed class InventoryWeightInvalidException()
	: InventoryException(
		"inventory_weight_invalid",
		"InventoryWeightInvalid",
		"Вага має бути невід'ємною та в допустимому діапазоні.")
{
}

/// <summary>
/// Розміщення предмета перевищило максимальну вагу вмісту інвентаря.
/// </summary>
public sealed class InventoryWeightLimitExceededException()
	: InventoryException(
		"inventory_weight_limit_exceeded",
		"InventoryWeightLimitExceeded",
		"Розміщення предмета перевищило максимальну вагу інвентаря.")
{
}

/// <summary>
/// Предмет-контейнер не можна знищити, поки в ньому є предмети.
/// </summary>
public sealed class InventoryItemContainerNotEmptyException()
	: InventoryException(
		"inventory_item_container_not_empty",
		"InventoryItemContainerNotEmpty",
		"Не можна знищити контейнер, поки в ньому залишаються предмети.")
{
}

/// <summary>
/// Код типу власника інвентаря має бути більшим за нуль.
/// </summary>
public sealed class InventoryOwnerTypeInvalidException()
	: InventoryException(
		"inventory_owner_type_invalid",
		"InventoryOwnerTypeInvalid",
		"Код типу власника інвентаря має бути більшим за нуль.")
{
}

/// <summary>
/// Ідентифікатор інвентаря вже збережено з іншим типом власника.
/// </summary>
public sealed class InventoryOwnerTypeConflictException()
	: InventoryException(
		"inventory_owner_type_conflict",
		"InventoryOwnerTypeConflict",
		"Інвентар уже збережено з іншим типом власника.")
{
}

/// <summary>
/// Інвентар змінився після завантаження і його поточну ревізію вже не можна зберегти.
/// </summary>
public sealed class InventoryConcurrencyException()
	: InventoryException(
		"inventory_concurrency_conflict",
		"InventoryConcurrencyConflict",
		"Інвентар уже змінився. Оновіть його стан і повторіть дію.",
		statusCode: 409)
{
}

/// <summary>
/// Ревізія інвентаря має бути невід'ємною, а збережена ревізія — більшою за нуль.
/// </summary>
public sealed class InventoryRevisionInvalidException()
	: InventoryException(
		"inventory_revision_invalid",
		"InventoryRevisionInvalid",
		"Ревізія інвентаря має некоректне значення.")
{
}

/// <summary>
/// Ідентифікатор предмета не може бути порожнім.
/// </summary>
public sealed class InventoryItemIdInvalidException()
	: InventoryException(
		"inventory_item_id_invalid",
		"InventoryItemIdInvalid",
		"Ідентифікатор предмета не може бути порожнім.")
{
}

/// <summary>
/// Максимальний розмір стека має бути більшим за нуль.
/// </summary>
public sealed class InventoryItemMaximumStackSizeInvalidException()
	: InventoryException(
		"inventory_item_maximum_stack_size_invalid",
		"InventoryItemMaximumStackSizeInvalid",
		"Максимальний розмір стека предмета має бути більшим за нуль.")
{
}

/// <summary>
/// Кількість предметів має бути в межах дозволеного розміру стека.
/// </summary>
public sealed class InventoryItemQuantityInvalidException()
	: InventoryException(
		"inventory_item_quantity_invalid",
		"InventoryItemQuantityInvalid",
		"Кількість предметів має бути більшою за нуль і не перевищувати розмір стека.")
{
}

/// <summary>
/// Предмети не можуть об'єднуватися в один стек.
/// </summary>
public sealed class InventoryItemStackIncompatibleException()
	: InventoryException(
		"inventory_item_stack_incompatible",
		"InventoryItemStackIncompatible",
		"Предмети не сумісні для об'єднання або розділення стека.")
{
}

/// <summary>
/// Предмет не розміщений у жодному слоті інвентаря.
/// </summary>
public sealed class InventoryItemNotPlacedException()
	: InventoryException(
		"inventory_item_not_placed",
		"InventoryItemNotPlaced",
		"Предмет не розміщений у вказаному слоті інвентаря.")
{
}

/// <summary>
/// Предмет уже розміщений в інвентарі.
/// </summary>
public sealed class InventoryItemAlreadyPlacedException()
	: InventoryException(
		"inventory_item_already_placed",
		"InventoryItemAlreadyPlaced",
		"Предмет уже розміщений в інвентарі.")
{
}

/// <summary>
/// Знищений предмет не можна повторно розмістити в інвентарі.
/// </summary>
public sealed class InventoryItemDestroyedException()
	: InventoryException(
		"inventory_item_destroyed",
		"InventoryItemDestroyed",
		"Знищений предмет не можна повторно використати або розмістити в інвентарі.")
{
}

/// <summary>
/// Вкладення інвентаря створило б цикл.
/// </summary>
public sealed class InventoryItemContainerCycleException()
	: InventoryException(
		"inventory_item_container_cycle",
		"InventoryItemContainerCycle",
		"Інвентар не можна помістити всередину самого себе або вкладеного в нього інвентаря.")
{
}

/// <summary>
/// Контекст дії інвентаря не містить коректних типів або ідентифікаторів джерела й актора.
/// </summary>
public sealed class InventoryOperationContextInvalidException()
	: InventoryException(
		"inventory_operation_context_invalid",
		"InventoryOperationContextInvalid",
		"Контекст дії інвентаря містить некоректне джерело або актора.")
{
}

/// <summary>
/// Запис зміни предмета для історії має некоректний ідентифікатор або місце розміщення.
/// </summary>
public sealed class InventoryOperationItemChangeInvalidException()
	: InventoryException(
		"inventory_operation_item_change_invalid",
		"InventoryOperationItemChangeInvalid",
		"Запис зміни предмета для історії некоректний.")
{
}
