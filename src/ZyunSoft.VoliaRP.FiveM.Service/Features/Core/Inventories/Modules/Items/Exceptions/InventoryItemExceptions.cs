using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

/// <summary>
/// Базовий виняток модуля екземплярів предметів.
/// </summary>
public abstract class InventoryItemException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemException))
{
}

public sealed class InventoryItemTypeInvalidException : InventoryItemException
{
	public InventoryItemTypeInvalidException()
		: base(
			"inventory_item_type_invalid",
			"InventoryItemTypeInvalid",
			"Простір імен або локальний код типу предмета є некоректним.")
	{
	}
}

public sealed class InventoryItemQuantityInvalidException : InventoryItemException
{
	public InventoryItemQuantityInvalidException()
		: base(
			"inventory_item_quantity_invalid",
			"InventoryItemQuantityInvalid",
			"Кількість предмета є некоректною.")
	{
	}
}

public sealed class InventoryItemRemovedException : InventoryItemException
{
	public InventoryItemRemovedException()
		: base(
			"inventory_item_removed",
			"InventoryItemRemoved",
			"Предмет уже вилучений з інвентаря.")
	{
	}
}

public sealed class InventoryItemAlreadyActiveException : InventoryItemException
{
	public InventoryItemAlreadyActiveException()
		: base(
			"inventory_item_already_active",
			"InventoryItemAlreadyActive",
			"Предмет уже є активним і не потребує відновлення.")
	{
	}
}

public sealed class InventoryItemStackLimitExceededException : InventoryItemException
{
	public InventoryItemStackLimitExceededException()
		: base(
			"inventory_item_stack_limit_exceeded",
			"InventoryItemStackLimitExceeded",
			"Кількість предметів у стосі перевищує допустимий ліміт.")
	{
	}
}

public sealed class InventoryItemSplitNotStackableException : InventoryItemException
{
	public InventoryItemSplitNotStackableException()
		: base(
			"inventory_item_split_not_stackable",
			"InventoryItemSplitNotStackable",
			"Цей предмет не можна розділити на стоси.")
	{
	}
}

public sealed class InventoryItemSplitQuantityInvalidException : InventoryItemException
{
	public InventoryItemSplitQuantityInvalidException()
		: base(
			"inventory_item_split_quantity_invalid",
			"InventoryItemSplitQuantityInvalid",
			"Кількість предметів для нового стосу має бути меншою за поточну кількість.")
	{
	}
}

public sealed class ItemInstanceIdInvalidException : InventoryItemException
{
	public ItemInstanceIdInvalidException()
		: base(
			"item_instance_id_invalid",
			"ItemInstanceIdInvalid",
			"Ідентифікатор екземпляра предмета має бути більшим за нуль.")
	{
	}
}
