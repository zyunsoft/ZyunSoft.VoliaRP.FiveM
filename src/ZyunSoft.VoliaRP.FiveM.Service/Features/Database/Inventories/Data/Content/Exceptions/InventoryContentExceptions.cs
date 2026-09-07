using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Exceptions;

public abstract class InventoryContentException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryContentException))
{
}

public sealed class InventoryContentInvalidException : InventoryContentException
{
	public InventoryContentInvalidException()
		: base("inventory_content_invalid", "InventoryContentInvalid", "Вміст інвентаря має некоректні дані.")
	{
	}
}

public sealed class InventoryContentSlotInvalidException : InventoryContentException
{
	public InventoryContentSlotInvalidException()
		: base("inventory_content_slot_invalid", "InventoryContentSlotInvalid", "Слот предмета не належить інвентарю.")
	{
	}
}

public sealed class InventoryContentSlotAlreadyOccupiedException : InventoryContentException
{
	public InventoryContentSlotAlreadyOccupiedException()
		: base("inventory_content_slot_already_occupied", "InventoryContentSlotAlreadyOccupied", "Слот інвентаря вже зайнятий.")
	{
	}
}

public sealed class InventoryContentAlreadyAssignedException : InventoryContentException
{
	public InventoryContentAlreadyAssignedException()
		: base("inventory_content_already_assigned", "InventoryContentAlreadyAssigned", "Предмет уже розміщений в інвентарі більше одного разу.")
	{
	}
}
