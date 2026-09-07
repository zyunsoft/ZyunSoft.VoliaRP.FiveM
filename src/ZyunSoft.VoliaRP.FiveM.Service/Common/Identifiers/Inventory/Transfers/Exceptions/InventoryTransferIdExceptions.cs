using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Transfers.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора переміщення предмета.
/// </summary>
public abstract class InventoryTransferIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryTransferIdException));

/// <summary>
/// Виникає, коли ідентифікатор переміщення предмета некоректний.
/// </summary>
public sealed class InventoryTransferIdInvalidException()
	: InventoryTransferIdException(
		"inventory_transfer_id_invalid",
		"InventoryTransferIdInvalid",
		"Ідентифікатор переміщення предмета має бути коректним.");
