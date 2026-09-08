using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Exceptions;

public abstract class InventoryIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryIdException))
{
}

public sealed class InventoryOwnerTypeInvalidException : InventoryIdException
{
	public InventoryOwnerTypeInvalidException()
		: base("inventory_owner_type_invalid", "InventoryOwnerTypeInvalid", "Тип власника інвентаря має некоректне значення.")
	{
	}
}

public sealed class InventoryOwnerIdInvalidException : InventoryIdException
{
	public InventoryOwnerIdInvalidException()
		: base("inventory_owner_id_invalid", "InventoryOwnerIdInvalid", "Ідентифікатор власника інвентаря має бути більшим за нуль.")
	{
	}
}

public sealed class InventoryTypeInvalidException : InventoryIdException
{
	public InventoryTypeInvalidException()
		: base("inventory_type_invalid", "InventoryTypeInvalid", "Тип інвентаря має некоректне значення.")
	{
	}
}
