using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора операції над предметами.
/// </summary>
public abstract class ItemOperationIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(ItemOperationIdException));

/// <summary>
/// Виникає, коли ідентифікатор операції над предметами некоректний.
/// </summary>
public sealed class ItemOperationIdInvalidException()
	: ItemOperationIdException(
		"item_operation_id_invalid",
		"ItemOperationIdInvalid",
		"Ідентифікатор операції над предметами має бути коректним.");
