using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Exceptions;

public abstract class InventoryOperationException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryOperationException))
{
}

public sealed class InventoryOperationActorTypeInvalidException : InventoryOperationException
{
	public InventoryOperationActorTypeInvalidException()
		: base(
			"inventory_operation_actor_type_invalid",
			"InventoryOperationActorTypeInvalid",
			"Тип актора операції інвентаря є некоректним.")
	{
	}
}

public sealed class InventoryOperationSourceTypeInvalidException : InventoryOperationException
{
	public InventoryOperationSourceTypeInvalidException()
		: base(
			"inventory_operation_source_type_invalid",
			"InventoryOperationSourceTypeInvalid",
			"Тип джерела операції інвентаря є некоректним.")
	{
	}
}

public sealed class InventoryOperationRequiredException : InventoryOperationException
{
	public InventoryOperationRequiredException()
		: base("inventory_operation_required", "InventoryOperationRequired", "Операцію інвентаря не знайдено.")
	{
	}
}

public sealed class OperationIdInvalidException : InventoryOperationException
{
	public OperationIdInvalidException()
		: base(
			"operation_id_invalid",
			"OperationIdInvalid",
			"Ідентифікатор операції над предметами має бути коректним.")
	{
	}
}

public sealed class InventoryItemTransferIdInvalidException : InventoryOperationException
{
	public InventoryItemTransferIdInvalidException()
		: base(
			"inventory_item_transfer_id_invalid",
			"InventoryItemTransferIdInvalid",
			"Ідентифікатор переміщення екземпляра предмета має бути коректним.")
	{
	}
}
