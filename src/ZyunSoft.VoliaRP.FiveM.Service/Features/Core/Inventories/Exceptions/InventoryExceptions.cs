using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

/// <summary>
/// Базовий виняток фічі інвентарів.
/// </summary>
public abstract class InventoryException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(InventoryException))
{
}

/// <summary>
/// Ключ сутності має містити додатний ID або пару додатних числових значень.
/// </summary>
public sealed class InventoryEntityKeyInvalidException()
	: InventoryException(
		"inventory_entity_key_invalid",
		"InventoryEntityKeyInvalid",
		"Ключ сутності має містити додатний ID або пару додатних числових значень.")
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
/// Номер слота має бути більшим за нуль.
/// </summary>
public sealed class InventorySlotInvalidException()
	: InventoryException(
		"inventory_slot_invalid",
		"InventorySlotInvalid",
		"Номер слота має бути більшим за нуль.")
{
}

/// <summary>
/// Код типу інвентаря має бути більшим за нуль.
/// </summary>
public sealed class InventoryTypeInvalidException()
	: InventoryException(
		"inventory_type_invalid",
		"InventoryTypeInvalid",
		"Код типу інвентаря має бути більшим за нуль.")
{
}

/// <summary>
/// Інвентар не має вільного місця для предмета.
/// </summary>
public sealed class InventoryFullException()
	: InventoryException(
		"inventory_full",
		"InventoryFull",
		"В інвентарі немає вільного місця для предмета.")
{
}

/// <summary>Додавання предмета перевищує граничну вагу інвентаря.</summary>
public sealed class InventoryWeightLimitExceededException()
	: InventoryException(
		"inventory_weight_limit_exceeded",
		"InventoryWeightLimitExceeded",
		"Додавання предмета перевищує граничну вагу інвентаря.")
{
}

/// <summary>
/// Код глобального типу предмета має бути більшим за нуль.
/// </summary>
public sealed class InventoryItemTypeInvalidException()
	: InventoryException(
		"inventory_item_type_invalid",
		"InventoryItemTypeInvalid",
		"Код типу предмета має бути більшим за нуль.")
{
}

/// <summary>
/// Вага має бути невід'ємною і вміщатися у підтримуваний числовий діапазон.
/// </summary>
public sealed class InventoryWeightInvalidException()
	: InventoryException(
		"inventory_weight_invalid",
		"InventoryWeightInvalid",
		"Вага має бути невід'ємною та не перевищувати підтримуваний діапазон.")
{
}

/// <summary>
/// Тип джерела або актора операції має бути більшим за нуль.
/// </summary>
public sealed class InventoryOperationContextTypeInvalidException()
	: InventoryException(
		"inventory_operation_context_type_invalid",
		"InventoryOperationContextTypeInvalid",
		"Тип джерела й тип актора операції мають бути більшими за нуль.")
{
}

/// <summary>
/// Джерело або актор операції має мати коректний ключ сутності.
/// </summary>
public sealed class InventoryOperationContextEntityKeyInvalidException()
	: InventoryException(
		"inventory_operation_context_entity_key_invalid",
		"InventoryOperationContextEntityKeyInvalid",
		"Джерело й актор операції мають мати коректні ключі сутностей.")
{
}

/// <summary>Опис слота не може бути відсутнім.</summary>
public sealed class InventorySlotDefinitionRequiredException()
	: InventoryException(
		"inventory_slot_definition_required",
		"InventorySlotDefinitionRequired",
		"Опис слота не може бути відсутнім.")
{
}

/// <summary>Номер слота повторюється в інвентарі.</summary>
public sealed class InventorySlotAlreadyDefinedException()
	: InventoryException(
		"inventory_slot_already_defined",
		"InventorySlotAlreadyDefined",
		"Номер слота повторюється в інвентарі.")
{
}

/// <summary>Для слота потрібно вказати хоча б один тип предмета.</summary>
public sealed class InventorySlotItemTypesRequiredException()
	: InventoryException(
		"inventory_slot_item_types_required",
		"InventorySlotItemTypesRequired",
		"Для слота потрібно вказати хоча б один тип предмета.")
{
}

/// <summary>Тип предмета повторюється в описі слота.</summary>
public sealed class InventorySlotItemTypeDuplicateException()
	: InventoryException(
		"inventory_slot_item_type_duplicate",
		"InventorySlotItemTypeDuplicate",
		"Тип предмета не може повторюватися в описі слота.")
{
}

/// <summary>Максимальна кількість предметів має бути більшою за нуль.</summary>
public sealed class InventoryMaximumItemCountInvalidException()
	: InventoryException(
		"inventory_maximum_item_count_invalid",
		"InventoryMaximumItemCountInvalid",
		"Максимальна кількість предметів має бути більшою за нуль.")
{
}

/// <summary>Максимальна кількість предметів перевищує кількість слотів.</summary>
public sealed class InventoryMaximumItemCountExceedsSlotCountException()
	: InventoryException(
		"inventory_maximum_item_count_exceeds_slot_count",
		"InventoryMaximumItemCountExceedsSlotCount",
		"Максимальна кількість предметів не може перевищувати кількість слотів.")
{
}

/// <summary>Тип предмета не дозволено розміщувати у вказаному слоті.</summary>
public sealed class InventoryItemNotAllowedInSlotException()
	: InventoryException(
		"inventory_item_not_allowed_in_slot",
		"InventoryItemNotAllowedInSlot",
		"Цей тип предмета не дозволено розміщувати у вказаному слоті.")
{
}

/// <summary>Тип предмета відповідає кільком слотам, тому слот не можна визначити автоматично.</summary>
public sealed class InventoryItemSlotAmbiguousException()
	: InventoryException(
		"inventory_item_slot_ambiguous",
		"InventoryItemSlotAmbiguous",
		"Тип предмета відповідає кільком слотам інвентаря.",
		500)
{
}

/// <summary>Інвентар із такою адресою вже створений.</summary>
public sealed class InventoryAlreadyExistsException()
	: InventoryException(
		"inventory_already_exists",
		"InventoryAlreadyExists",
		"Інвентар із такою адресою вже створений.",
		409)
{
}
