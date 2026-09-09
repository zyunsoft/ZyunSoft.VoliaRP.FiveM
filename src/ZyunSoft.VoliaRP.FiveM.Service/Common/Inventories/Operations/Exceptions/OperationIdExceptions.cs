using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора операції над предметами.
/// </summary>
public abstract class OperationIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
		typeof(OperationIdException));

/// <summary>
/// Виникає, коли ідентифікатор операції над предметами некоректний.
/// </summary>
public sealed class OperationIdInvalidException()
	: OperationIdException(
		"operation_id_invalid",
		"OperationIdInvalid",
		"Ідентифікатор операції над предметами має бути коректним.");
