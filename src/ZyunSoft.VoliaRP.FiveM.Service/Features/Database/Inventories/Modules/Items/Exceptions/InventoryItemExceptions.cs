using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;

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
