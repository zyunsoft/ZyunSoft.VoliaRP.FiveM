using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Ownership.Exceptions;

/// <summary>
/// Базовий виняток перевірки власності предмета.
/// </summary>
public abstract class InventoryItemOwnershipException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: InventoryException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(InventoryItemOwnershipException));

/// <summary>
/// Виникає, коли предмет не належить вказаному інвентарю.
/// </summary>
public sealed class InventoryItemNotOwnedException()
	: InventoryItemOwnershipException(
		"inventory_item_not_owned",
		"InventoryItemNotOwned",
		"Предмет не належить вказаному інвентарю.");
