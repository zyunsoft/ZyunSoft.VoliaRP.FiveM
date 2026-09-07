using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Transfer.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора переміщення предмета.
/// </summary>
public abstract class ItemTransferIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(ItemTransferIdException));

/// <summary>
/// Виникає, коли ідентифікатор переміщення предмета некоректний.
/// </summary>
public sealed class ItemTransferIdInvalidException()
	: ItemTransferIdException(
		"item_transfer_id_invalid",
		"ItemTransferIdInvalid",
		"Ідентифікатор переміщення предмета має бути коректним.");
