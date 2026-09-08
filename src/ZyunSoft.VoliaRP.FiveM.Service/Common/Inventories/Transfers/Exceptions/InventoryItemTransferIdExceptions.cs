using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора переміщення екземпляра предмета.
/// </summary>
public abstract class InventoryItemTransferIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemTransferIdException));

/// <summary>
/// Виникає, коли ідентифікатор переміщення екземпляра предмета некоректний.
/// </summary>
public sealed class InventoryItemTransferIdInvalidException()
	: InventoryItemTransferIdException(
		"inventory_item_transfer_id_invalid",
		"InventoryItemTransferIdInvalid",
		"Ідентифікатор переміщення екземпляра предмета має бути коректним.");
