using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора екземпляра предмета.
/// </summary>
public abstract class InventoryItemInstanceIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemInstanceIdException));

/// <summary>
/// Виникає, коли ідентифікатор екземпляра предмета некоректний.
/// </summary>
public sealed class InventoryItemInstanceIdInvalidException()
	: InventoryItemInstanceIdException(
		"inventory_item_instance_id_invalid",
		"InventoryItemInstanceIdInvalid",
		"Ідентифікатор екземпляра предмета має бути більшим за нуль.");
