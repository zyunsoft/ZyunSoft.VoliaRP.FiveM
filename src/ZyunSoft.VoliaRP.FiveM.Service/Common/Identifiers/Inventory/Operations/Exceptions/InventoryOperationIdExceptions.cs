using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора операції над предметами.
/// </summary>
public abstract class InventoryOperationIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryOperationIdException));

/// <summary>
/// Виникає, коли ідентифікатор операції над предметами некоректний.
/// </summary>
public sealed class InventoryOperationIdInvalidException()
	: InventoryOperationIdException(
		"inventory_operation_id_invalid",
		"InventoryOperationIdInvalid",
		"Ідентифікатор операції над предметами має бути коректним.");
