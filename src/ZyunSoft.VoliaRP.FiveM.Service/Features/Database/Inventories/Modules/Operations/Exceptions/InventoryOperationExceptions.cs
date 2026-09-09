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

public sealed class InventoryOperationRequiredException : InventoryOperationException
{
	public InventoryOperationRequiredException()
		: base("inventory_operation_required", "InventoryOperationRequired", "Операцію інвентаря не знайдено.")
	{
	}
}
